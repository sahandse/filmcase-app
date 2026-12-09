import 'dart:async';
import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key, this.url, this.title});
  final String? url;
  final String? title;
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> with WidgetsBindingObserver {
  VideoPlayerController? _vp;
  SharedPreferences? _prefs;
  Timer? _hide, _sleep, _save;
  String? _error;
  bool _controls = true, _locked = false, _loading = true, _full = false;
  BoxFit _fit = BoxFit.contain;
  double _speed = 1;
  int _generation = 0;
  int _sleepMinutes = 0;
  String get _key => 'filmcase_position_${base64Url.encode(utf8.encode(widget.url ?? ''))}';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  Future<void> _init() async {
    final generation = ++_generation;
    final old = _vp;
    old?.removeListener(_onVideo);
    setState(() { _vp = null; _error = null; _loading = true; });
    await old?.dispose();
    VideoPlayerController? controller;
    try {
      final url = widget.url?.trim() ?? '';
      if (url.isEmpty) throw const FormatException('empty URL');
      final uri = Uri.parse(url);
      if (url.startsWith('/') || uri.scheme == 'file') {
        controller = VideoPlayerController.file(uri.scheme == 'file' ? File.fromUri(uri) : File(url));
      } else if (uri.scheme == 'http' || uri.scheme == 'https') {
        controller = VideoPlayerController.networkUrl(uri);
      } else {
        throw const FormatException('unsupported URL');
      }
      final prefs = await SharedPreferences.getInstance();
      await controller.initialize();
      final position = prefs.getInt(_key) ?? 0;
      final duration = controller.value.duration.inMilliseconds;
      if (position > 0 && position < duration - 10000) {
        await controller.seekTo(Duration(milliseconds: position));
      }
      await controller.setPlaybackSpeed(_speed);
      if (!mounted || generation != _generation) { await controller.dispose(); return; }
      _prefs = prefs;
      _vp = controller;
      controller.addListener(_onVideo);
      setState(() => _loading = false);
      await controller.play();
      if (!mounted || generation != _generation) return;
      _save?.cancel();
      _save = Timer.periodic(const Duration(seconds: 10), (_) => _persist());
      _armHide();
    } catch (_) {
      if (_vp == controller) {
        controller?.removeListener(_onVideo);
        _vp = null;
      }
      await controller?.dispose();
      if (mounted && generation == _generation) setState(() {
        _loading = false;
        _error = 'پخش ویدیو ناموفق بود. اتصال یا فایل را بررسی کنید.';
      });
    }
  }

  void _onVideo() {
    if (!mounted) return;
    if (_vp?.value.hasError == true) {
      setState(() => _error = 'پخش متوقف شد. دوباره تلاش کنید.');
    }
  }

  void _persist() {
    final value = _vp?.value;
    if (value == null || !value.isInitialized) return;
    final duration = value.duration.inMilliseconds;
    final pos = value.position.inMilliseconds;
    if (duration <= 0) return;
    _prefs?.setInt(_key, pos >= duration - 5000 ? 0 : pos);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _persist();
      _vp?.pause();
    }
  }

  void _armHide() {
    _hide?.cancel();
    _hide = Timer(const Duration(seconds: 4), () {
      if (mounted && _vp?.value.isPlaying == true && !_locked) setState(() => _controls = false);
    });
  }

  void _show() {
    setState(() => _controls = true);
    _armHide();
  }

  Future<void> _seek(int seconds) async {
    final c = _vp;
    if (c == null) return;
    final pos = (c.value.position.inMilliseconds + seconds * 1000).clamp(0, c.value.duration.inMilliseconds).toInt();
    await c.seekTo(Duration(milliseconds: pos));
    if (mounted) _show();
  }

  Future<void> _toggle() async {
    final c = _vp;
    if (c == null) return;
    if (c.value.isPlaying) { await c.pause(); _persist(); } else { await c.play(); }
    if (mounted) _show();
  }

  Future<void> _fullscreen() async {
    setState(() => _full = !_full);
    await SystemChrome.setEnabledSystemUIMode(_full ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations(_full
      ? [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]
      : DeviceOrientation.values);
  }

  void _setSleep(int minutes) {
    _sleep?.cancel();
    setState(() => _sleepMinutes = minutes);
    if (minutes > 0) {
      _sleep = Timer(Duration(minutes: minutes), () {
        _vp?.pause();
        _persist();
        if (mounted) setState(() { _sleepMinutes = 0; _controls = true; });
      });
    }
  }

  String _time(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  @override
  void dispose() {
    ++_generation;
    WidgetsBinding.instance.removeObserver(this);
    _persist();
    _hide?.cancel(); _sleep?.cancel(); _save?.cancel();
    _vp?.removeListener(_onVideo);
    _vp?.dispose();
    if (_full) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _vp;
    if (_loading || _error != null || c == null) {
      return Scaffold(backgroundColor: Colors.black, appBar: AppBar(backgroundColor: Colors.black),
        body: Center(child: _loading ? const CircularProgressIndicator() : Padding(
          padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(_error ?? 'ویدیو در دسترس نیست', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _init, child: const Text('تلاش مجدد')),
          ]))));
    }
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(child: ValueListenableBuilder<VideoPlayerValue>(
        valueListenable: c,
        builder: (context, value, _) {
          final duration = value.duration.inMilliseconds;
          final position = value.position.inMilliseconds.clamp(0, duration).toDouble();
          return Stack(fit: StackFit.expand, children: [
            Center(child: ClipRect(child: SizedBox.expand(child: FittedBox(
              fit: _fit, child: SizedBox(width: value.size.width, height: value.size.height, child: VideoPlayer(c)),
            )))),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () { if (!_locked) { if (_controls) { setState(() => _controls = false); } else { _show(); } } },
              onDoubleTapDown: (details) { if (!_locked) _seek(details.localPosition.dx < MediaQuery.sizeOf(context).width / 2 ? -10 : 10); },
              onDoubleTap: () {},
            ),
            if (value.isBuffering) const Center(child: CircularProgressIndicator()),
            if (_locked) Positioned(top: 12, right: 12, child: IconButton(
              tooltip: 'باز کردن قفل', icon: const Icon(Icons.lock, color: Colors.white), onPressed: () {setState(() => _locked = false); _show();})),
            if (_controls && !_locked) ...[
              const IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Colors.black87, Colors.transparent, Colors.transparent, Colors.black87],
                stops: [0, .28, .65, 1],
              )))),
              Align(alignment: Alignment.topCenter, child: Row(children: [
                IconButton(tooltip: 'بازگشت', icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).maybePop()),
                Expanded(child: Text(widget.title ?? 'فیلم کیس', maxLines: 1, overflow: TextOverflow.ellipsis)),
                IconButton(tooltip: 'قفل صفحه', icon: const Icon(Icons.lock_open), onPressed: () => setState(() => _locked = true)),
              ])),
              Center(child: Row(mainAxisSize: MainAxisSize.min, textDirection: TextDirection.ltr, children: [
                IconButton(iconSize: 36, tooltip: '۱۰ ثانیه عقب', icon: const Icon(Icons.replay_10), onPressed: () => _seek(-10)),
                IconButton(iconSize: 64, tooltip: 'پخش / توقف', icon: Icon(value.isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill), onPressed: _toggle),
                IconButton(iconSize: 36, tooltip: '۱۰ ثانیه جلو', icon: const Icon(Icons.forward_10), onPressed: () => _seek(10)),
              ])),
              Align(alignment: Alignment.bottomCenter, child: Padding(padding: const EdgeInsets.all(12), child: Column(mainAxisSize: MainAxisSize.min, children: [
                Directionality(textDirection: TextDirection.ltr, child: Row(children: [
                  Text(_time(value.position)),
                  Expanded(child: Slider(value: position, max: duration > 0 ? duration.toDouble() : 1,
                    onChangeStart: (_) => _hide?.cancel(),
                    onChanged: duration <= 0 ? null : (v) => c.seekTo(Duration(milliseconds: v.toInt())),
                    onChangeEnd: (_) => _armHide())),
                  Text(_time(value.duration)),
                ])),
                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  PopupMenuButton<double>(tooltip: 'سرعت پخش', child: Padding(padding: const EdgeInsets.all(8), child: Text('${_speed}x')),
                    onSelected: (speed) async { await c.setPlaybackSpeed(speed); if (mounted) setState(() => _speed = speed); },
                    itemBuilder: (_) => [for(final speed in [.5,.75,1.0,1.25,1.5,1.75,2.0]) PopupMenuItem(value: speed, child: Text('${speed}x'))]),
                  IconButton(tooltip: 'نسبت تصویر', icon: const Icon(Icons.aspect_ratio), onPressed: () => setState(() => _fit = _fit == BoxFit.contain ? BoxFit.cover : _fit == BoxFit.cover ? BoxFit.fill : BoxFit.contain)),
                  PopupMenuButton<int>(tooltip: 'تایمر خواب', icon: Icon(_sleepMinutes > 0 ? Icons.timer : Icons.timer_outlined),
                    onSelected: _setSleep, itemBuilder: (_) => [for(final m in [0,15,30,45,60]) PopupMenuItem(value: m, child: Text(m == 0 ? 'خاموش' : '$m دقیقه'))]),
                  IconButton(tooltip: 'تمام صفحه', icon: Icon(_full ? Icons.fullscreen_exit : Icons.fullscreen), onPressed: _fullscreen),
                ]),
              ]))),
            ],
          ]);
        },
      )),
    );
  }
}
