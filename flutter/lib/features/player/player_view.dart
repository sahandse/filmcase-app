import '../../core/models/filmcase_models.dart';
import 'dart:async';
import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'playback_engine.dart';
import '../settings/release_links.dart';
import '../history/watch_history.dart';
import '../sync/domain/usecases/save_progress_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'presentation/pages/player/controller/cubit/player_cubit.dart';
import '../tv/tv_catalog.dart';
import '../../core/family/family_mode.dart';
import '../../core/theme/app_theme.dart';

class PlayerView extends StatefulWidget {
  const PlayerView({super.key, this.url, this.title, this.sources = const [], this.mediaKey, this.slug, this.poster,this.nextAvailable=false});
  final String? url;
  final String? title;
  final String? mediaKey;
  final String? slug;
  final String? poster;
  final bool nextAvailable;
  final List<Map<String, dynamic>> sources;
  @override
  State<PlayerView> createState() => _PlayerViewState();
}

class _PlayerViewState extends State<PlayerView> with WidgetsBindingObserver {
  FilmcasePlaybackEngine? _vp;
  final _remoteFocus = FocusNode(debugLabel: 'TV player');
  final _playFocus = FocusNode(debugLabel: 'TV play');
  bool _dialogOpen = false;
  SharedPreferences? _prefs;
  Timer? _hide, _sleep, _save, _stall;
  String? _error;
  bool _controls = true, _locked = false, _loading = true, _full = false;
  BoxFit _fit = BoxFit.contain;
  double _speed = 1;
  int _generation = 0;
  int _sleepMinutes = 0;
  late String _activeUrl = widget.url ?? '';
  bool _captionsEnabled = false;
  double _captionSize = 18;
  Color _captionColor = Colors.white;
  bool _captionBackground = true;
  List<_CaptionCue> _captions = [];
  int _captionSecondMs=-1;
  List<_CaptionCue>? _cachedCaptionList;
  String _cachedCaption='';
  String _captionAt(Duration position){
    if(!_captionsEnabled)return '';
    position=position+Duration(milliseconds:_captionOffsetMs);
    final ms=position.inMilliseconds;
    // Reuse text only at identical timestamps; preserve exact cue boundaries.
    if(identical(_cachedCaptionList,_captions)&&ms==_captionSecondMs)return _cachedCaption;
    _cachedCaptionList=_captions;_captionSecondMs=ms;
    _cachedCaption=_captions.where((cue)=>position>=cue.start&&position<cue.end).map((cue)=>cue.text).join('\n');
    return _cachedCaption;
  }
  int _captionGeneration = 0;
  double? _scrub;
  bool _disposed=false;
  bool _nextRequested=false;
  Duration? _lastPlaybackPosition;
  bool _recovering=false;
  bool _autoRecovered=false;
  bool? _preferNative;
  int _captionOffsetMs=0;
  Map<String,String> _mediaHeaders(String url){
    final result=<String,String>{};
    for(final source in widget.sources.where((s)=>s['url']?.toString()==url)){
      final raw=source['http_headers']??source['headers'];
      final entries=<String,dynamic>{if(raw is Map)for(final e in raw.entries)e.key.toString():e.value,
        if(source['referer']!=null)'Referer':source['referer'],
        if(source['user_agent']!=null)'User-Agent':source['user_agent']};
      for(final e in entries.entries){
        final name=e.key.toLowerCase(), value=e.value?.toString()??'';
        // Never forward account credentials or arbitrary headers to a CDN.
        if(const ['referer','user-agent','origin','accept'].contains(name)&&value.isNotEmpty&&value.length<=2048&&!value.contains(RegExp(r'[\r\n]')))result[e.key]=value;
      }
    }
    return result;
  }
  Future<void> _retryPlayback() async {
    if(_recovering||_loading||!FamilyMode.canPlay(_activeUrl))return;
    _recovering=true;
    _autoRecovered=false;
    final position=_lastPlaybackPosition??_vp?.value.position;
    try{await _init(resumeAt:position);}finally{_recovering=false;}
  }
  Future<void> _nextEpisode() async {
    if(_nextRequested||!widget.nextAvailable||!mounted||!FamilyMode.canPlay(_activeUrl))return;
    _nextRequested=true;
    _persist();
    await _vp?.pause();
    if(mounted)context.pop('next_episode');
  }
  static const _accent = AppColors.primary;
  static const _screenChannel = MethodChannel('filmcase/screen');
  void _keepScreenOn(bool enabled) {
    _screenChannel.invokeMethod('setKeepScreenOn', {'enabled': enabled}).catchError((_) {});
  }
  String get _subtitleUrl {
    for (final source in widget.sources) {
      if (source['url']?.toString() == _activeUrl) return (source['subtitle_url'] ?? source['subtitleUrl'] ?? '').toString();
    }
    return '';
  }
  String _sourceLabel(Map<String, dynamic> s) => [mediaQualityLabel(s), mediaVersionLabel(s), mediaSizeLabel(s)].where((v) => v.isNotEmpty).join(' • ');
  String get _key => 'filmcase_position_${base64Url.encode(utf8.encode(widget.mediaKey ?? widget.url ?? ''))}';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _keepScreenOn(true);
    if (TvDevice.active) SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _init();
  }

  Future<void> _init({Duration? resumeAt, bool autoPlay = true}) async {
    if(!mounted||_disposed)return;
    final generation = ++_generation;
    ++_captionGeneration;
    _captions=[];
    _save?.cancel(); _hide?.cancel(); _stall?.cancel();
    final old = _vp;
    old?.removeListener(_onVideo);
    setState(() { _vp = null; _error = null; _loading = true; _scrub=null; });
    await old?.dispose();
    if(!mounted||generation!=_generation)return;
    FilmcasePlaybackEngine? controller;
    try {
      final url = _activeUrl.trim();
      if (url.isEmpty) throw const FormatException('empty URL');
      if (!FamilyMode.canPlay(url)) throw const FormatException('restricted');
      final uri = Uri.parse(url);
      if (url.startsWith('/') || uri.scheme == 'file') {
        controller = FilmcasePlaybackEngine((uri.scheme == 'file' ? File.fromUri(uri) : File(url)).uri);
      } else if (uri.scheme == 'http' || uri.scheme == 'https') {
        final source=widget.sources.where((s)=>s['url']?.toString()==url);
        controller = FilmcasePlaybackEngine(uri, hls:isHlsMedia({'url':url})||source.any(isHlsMedia),headers:_mediaHeaders(url),preferNative:_preferNative);
      } else {
        throw const FormatException('unsupported URL');
      }
      final prefs = await SharedPreferences.getInstance();
      if(!mounted||generation!=_generation||!FamilyMode.canPlay(url)){await controller.dispose();return;}
      await controller.initialize();
      final position = resumeAt?.inMilliseconds ?? prefs.getInt(_key) ?? 0;
      final duration = controller.value.duration.inMilliseconds;
      if (position > 0 && position < duration - 10000) {
        await controller.seekTo(Duration(milliseconds: position));
        if (mounted) {
          final minute = (position / 60000).floor() + 1;
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
            content: Text('ادامه از دقیقه $minute'),
            duration: const Duration(seconds: 3),
          ));
        }
      }
      await controller.setPlaybackSpeed(_speed);
      if (!mounted || generation != _generation || !FamilyMode.canPlay(url)) { await controller.dispose(); return; }
      _prefs = prefs;
      _captionSize = (prefs.getDouble('filmcase_caption_size') ?? 18).clamp(12.0, 32.0).toDouble();
      _captionColor = Color(prefs.getInt('filmcase_caption_color') ?? 0xFFFFFFFF);
      _captionBackground = prefs.getBool('filmcase_caption_background') ?? true;
      _captionOffsetMs=prefs.getInt('filmcase_caption_offset_ms')??0;
      _captionsEnabled = prefs.getBool('filmcase_captions_enabled') ?? false;
      _vp = controller;
      controller.addListener(_onVideo);
      setState(() => _loading = false);
      if (autoPlay) await controller.play();
      _loadCaptions();
      if (!mounted || generation != _generation) return;
      _save?.cancel();
      _save = Timer.periodic(const Duration(seconds: 10), (_) => _persist());
      _armHide();
    } catch (_) {
      final hls=isHlsMedia({'url':_activeUrl})||widget.sources.any((s)=>s['url']?.toString()==_activeUrl&&isHlsMedia(s));
      if (_vp == controller) {
        controller?.removeListener(_onVideo);
        _vp = null;
      }
      await controller?.dispose();
      if (mounted && generation == _generation) setState(() {
        _loading = false;
        _error = hls?'پخش HLS ناموفق بود. هر دو موتور پخش بررسی شدند؛ دسترسی به فهرست پخش و قطعه‌های ویدیو را بررسی کنید.':'پخش ویدیو ناموفق بود. اتصال یا فایل را بررسی کنید.';
      });
    }
  }

  Future<void> _switchSource(String url) async {
    if (url == _activeUrl || _loading || !FamilyMode.canPlay(url)) return;
    if (!widget.sources.any((s) => s['url']?.toString() == url && s['access_mode'] != 'paid' && s['playable'] != false)) return;
    final position = _vp?.value.position;
    final playing = _vp?.value.isPlaying ?? true;
    _persist();
    _activeUrl = url;
    _autoRecovered=false;_preferNative=null;_lastPlaybackPosition=position;
    ++_captionGeneration;
    _captions = [];
    await _init(resumeAt: position, autoPlay: playing);
  }

  Future<void> _loadCaptions() async {
    final generation = ++_captionGeneration;
    final url = _subtitleUrl;
    if (url.isEmpty) return;
    try {
      final uri = Uri.parse(url);
      String raw;
      if (_activeUrl.startsWith('/') || _activeUrl.startsWith('file:')) {
        final file = uri.scheme == 'file' ? File.fromUri(uri) : File(url);
        if (!await file.exists() || await file.length() > 2000000) return;
        raw = await file.readAsString();
      } else {
      if (uri.scheme != 'https' && uri.scheme != 'http') return;
      final response = await Dio(BaseOptions(connectTimeout: const Duration(seconds: 10), receiveTimeout: const Duration(seconds: 15))).get<String>(
        url, options: Options(responseType: ResponseType.plain),
      );
      raw = response.data ?? '';
      }
      if (raw.length > 2000000) return;
      final cues = _parseCaptions(raw);
      if (!mounted || generation != _captionGeneration) return;
      setState(() => _captions = cues);
    } catch (_) {
      if (mounted && generation == _captionGeneration) setState(() => _captions = []);
    }
  }

  Future<void> _tracks() async {
    final engine=_vp;
    if(engine==null)return;
    _hide?.cancel();
    await showModalBottomSheet<void>(context:context,builder:(ctx)=>SafeArea(child:ListView(shrinkWrap:true,children:[
      const ListTile(title:Text('ترک‌های صوتی و زیرنویس داخلی')),
      for(final t in engine.audioTracks)ListTile(leading:const Icon(Icons.audiotrack),title:Text('صدا: '+(t.title??t.language??t.id)),onTap:()async{await engine.selectAudio(t);if(ctx.mounted)Navigator.pop(ctx);}),
      for(final t in engine.subtitleTracks)ListTile(leading:const Icon(Icons.subtitles),title:Text('زیرنویس: '+(t.title??t.language??t.id)),onTap:()async{await engine.selectSubtitle(t);if(ctx.mounted)Navigator.pop(ctx);}),
    ])));
    if(mounted)_show();
  }
  Future<void> _captionSettings() async {
    _hide?.cancel();
    await showModalBottomSheet<void>(context: context, builder: (context) => StatefulBuilder(
      builder: (context, update) => SafeArea(child: Padding(padding: const EdgeInsets.all(20), child: Column(
        mainAxisSize: MainAxisSize.min, children: [
          const Text('تنظیمات زیرنویس', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text('اندازه: ${_captionSize.round()}'),
          Slider(min: 12, max: 32, divisions: 10, value: _captionSize, onChanged: (v) {update(() => _captionSize = v); setState(() {});}),
          Wrap(spacing: 8, children: [
            for (final color in [Colors.white, Colors.yellow, Colors.orange])
              ChoiceChip(label: Icon(Icons.circle, color: color), selected: _captionColor == color, onSelected: (_) {update(() => _captionColor = color); setState(() {});}),
          ]),
          Text('هماهنگی زیرنویس: ${(_captionOffsetMs/1000).toStringAsFixed(1)} ثانیه'),
          Slider(min:-10000,max:10000,divisions:40,value:_captionOffsetMs.clamp(-10000,10000).toDouble(),onChanged:(v){update(()=>_captionOffsetMs=v.round());setState((){});}),
          SwitchListTile(title: const Text('پس‌زمینه تیره'), value: _captionBackground, onChanged: (v) {update(() => _captionBackground = v); setState(() {});}),
        ],
      ))),
    ));
    _prefs?.setInt('filmcase_caption_offset_ms',_captionOffsetMs);
    _prefs?.setDouble('filmcase_caption_size', _captionSize);
    _prefs?.setInt('filmcase_caption_color', _captionColor.toARGB32());
    _prefs?.setBool('filmcase_caption_background', _captionBackground);
    if (mounted) _show();
  }

  void _onVideo() {
    if (!mounted||_disposed) return;
    final value=_vp?.value;
    if(value!=null&&value.isInitialized&&!value.hasError)_lastPlaybackPosition=value.position;
    if(value?.isBuffering==true&&value?.isPlaying==true&&!_autoRecovered&&!_recovering&&!_loading&&!TvDevice.active){
      _stall??=Timer(const Duration(seconds:35),(){
        _stall=null;
        if(!mounted||_disposed||_vp?.value.isBuffering!=true||_vp?.value.isPlaying!=true||_recovering||_autoRecovered)return;
        final controller=_vp!;
        _autoRecovered=true;_recovering=true;_preferNative=!controller.usingNative;
        unawaited(Future<void>(()async{
          try{if(mounted&&identical(_vp,controller))await _init(resumeAt:_lastPlaybackPosition);}
          finally{_recovering=false;}
        }));
      });
    }else{_stall?.cancel();_stall=null;}
    if (_vp?.value.hasError == true && _error==null) {
      final controller=_vp;
      if(!_autoRecovered&&!_recovering&&!_loading&&controller!=null&&!TvDevice.active&&FamilyMode.canPlay(_activeUrl)){
        _autoRecovered=true;
        _recovering=true;
        _preferNative=!controller.usingNative;
        final resume=_lastPlaybackPosition;
        unawaited(Future<void>(()async{
          try{if(mounted&&!_disposed&&identical(_vp,controller))await _init(resumeAt:resume);}
          finally{_recovering=false;if(mounted&&_vp?.value.hasError==true&&_error==null)setState(()=>_error='پخش متوقف شد. دوباره تلاش کنید.');}
        }));
      }else if(!_recovering){
        setState(() => _error = 'پخش متوقف شد. اتصال اینترنت یا کیفیت دیگری را بررسی کنید.');
      }
    }
    if(widget.nextAvailable&&_vp?.value.isCompleted==true&&!_controls){setState(()=>_controls=true);}
  }

  void _persist() {
    final value = _vp?.value;
    if (value == null || !value.isInitialized) return;
    final duration = value.duration.inMilliseconds;
    final pos = value.position.inMilliseconds;
    if (duration <= 0) return;
    if(FamilyMode.enabled.value)return;
    _prefs?.setInt(_key, pos >= duration - 5000 ? 0 : pos);
    final prefs = _prefs;
    final safeUri=Uri.tryParse(_activeUrl);
    if (!FamilyMode.enabled.value && prefs != null && widget.slug != null && widget.mediaKey != null && pos >= 10000) {
      final streamUrl = safeUri!=null && safeUri.scheme=='https' && safeUri.host.isNotEmpty && !safeUri.hasQuery && !safeUri.hasFragment && safeUri.userInfo.isEmpty ? _activeUrl : null;
      unawaited(WatchHistory.record(prefs, {'key': widget.mediaKey, 'slug': widget.slug, 'title': widget.title, 'poster': widget.poster, 'position': pos, 'duration': duration, 'completed': pos >= duration - 5000, 'stream_url': streamUrl}));
      // Signed-in users continue from the same place on other devices.
      unawaited(context.read<PlayerCubit>().saveProgress(titleKey: widget.mediaKey!, streamUrl: streamUrl, positionMs: pos, durationMs: duration));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _stall?.cancel();_stall=null;
      _persist();
      _vp?.pause();
    }
  }

  void _armHide() {
    _hide?.cancel();
    _hide = Timer(const Duration(seconds: 3), () {
      if (mounted && !_dialogOpen && _vp?.value.isPlaying == true && !_locked) {
        setState(() => _controls = false);
        if (TvDevice.active) _remoteFocus.requestFocus();
      }
    });
  }

  void _show() {
    setState(() => _controls = true);
    _armHide();
    if (TvDevice.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _controls && !_dialogOpen) _playFocus.requestFocus();
      });
    }
  }

  Future<void> _seek(int seconds) async {
    final c = _vp;
    if (c == null || c.value.duration<=Duration.zero) return;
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
    _disposed=true;
    _keepScreenOn(false);
    ++_generation;
    ++_captionGeneration;
    WidgetsBinding.instance.removeObserver(this);
    _persist();
    _hide?.cancel(); _sleep?.cancel(); _save?.cancel();_stall?.cancel();
    _vp?.removeListener(_onVideo);
    _vp?.dispose();
    _remoteFocus.dispose(); _playFocus.dispose();
    if (_full || TvDevice.active) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    }
    super.dispose();
  }


  KeyEventResult _remoteKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (_dialogOpen) return KeyEventResult.ignored;
    if (key == LogicalKeyboardKey.mediaPlayPause || key == LogicalKeyboardKey.mediaPlay || key == LogicalKeyboardKey.mediaPause) {
      if (event is KeyDownEvent) {
        final playing = _vp?.value.isPlaying ?? false;
        if (key == LogicalKeyboardKey.mediaPlayPause || (key == LogicalKeyboardKey.mediaPlay && !playing) || (key == LogicalKeyboardKey.mediaPause && playing)) _toggle();
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.mediaFastForward || key == LogicalKeyboardKey.mediaRewind) {
      _seek(key == LogicalKeyboardKey.mediaFastForward ? 10 : -10);
      return KeyEventResult.handled;
    }
    if (!_controls) {
      if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.arrowRight) {
        _seek(key == LogicalKeyboardKey.arrowLeft ? -10 : 10);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.select || key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.arrowDown) {
        _show();
        return KeyEventResult.handled;
      }
    } else {
      _armHide();
    }
    return KeyEventResult.ignored;
  }

  Future<void> _tvOptions<T>(String title, List<T> values, String Function(T) label, T current, FutureOr<void> Function(T) apply) async {
    _hide?.cancel();
    _dialogOpen = true;
    try {
      final result = await showDialog<T>(context: context, builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF181818),
        title: Text(title),
        content: SizedBox(width: 440, height: 300, child: ListView(children: [
          for (final item in values) TvFocusTile(
            autofocus: item == current, selected: item == current,
            onPressed: () => Navigator.pop(ctx, item),
            child: Padding(padding: const EdgeInsets.all(14), child: Text(label(item))),
          ),
        ])),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('بستن'))],
      ));
      if (mounted && result != null) await apply(result);
    } finally {
      _dialogOpen = false;
      if (mounted) _show();
    }
  }

  Widget _tvPlayer(FilmcasePlaybackEngine c) {
    final compact = MediaQuery.sizeOf(context).width < 1080;
    return Scaffold(
    backgroundColor: Colors.black,
    body: Focus(
      focusNode: _remoteFocus, onKeyEvent: _remoteKey,
      child: ValueListenableBuilder<VideoPlayerValue>(
        valueListenable: c,
        builder: (context, value, _) {
          final duration = value.duration.inMilliseconds;
          final position = value.position.inMilliseconds.clamp(0, duration).toDouble();
          final caption = _captionAt(value.position);
          final sources = widget.sources.where((s) => (s['url']?.toString() ?? '').isNotEmpty && FamilyMode.canPlay(s['url'].toString()) && s['access_mode'] != 'paid').toList();
          return Stack(fit: StackFit.expand, children: [
            Center(child: ClipRect(child: SizedBox.expand(child: FittedBox(fit: _fit, child: SizedBox(width: value.size.width, height: value.size.height, child: c.video()))))),
            if (value.isBuffering) const Center(child: CircularProgressIndicator()),
            if (caption.isNotEmpty) Positioned(left: 30, right: 30, bottom: _controls ? 150 : 35, child: Center(child: Container(
              color: _captionBackground ? Colors.black87 : Colors.transparent,
              padding: const EdgeInsets.all(6),
              child: Text(caption, textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Vazirmatn', color: _captionColor, fontSize: _captionSize + 4, shadows: const [Shadow(color: Colors.black, blurRadius: 4)])),
            ))),
            if (_controls) ...[
              const IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black87, Colors.transparent, Colors.transparent, Colors.black], stops: [0,.28,.52,1])))),
              Positioned(top: 18, right: 28, left: 28, child: Row(children: [
                IconButton(icon: const Icon(Icons.arrow_back), tooltip: 'بازگشت', onPressed: () => Navigator.of(context).maybePop()),
                Expanded(child: Text(widget.title ?? 'فیلم کیس', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis)),
                if (_sleepMinutes > 0) Text('تایمر خواب: ' + _sleepMinutes.toString() + ' دقیقه'),
              ])),
              Positioned(bottom: compact ? 12 : 20, right: compact ? 18 : 32, left: compact ? 18 : 32, child: Column(mainAxisSize: MainAxisSize.min, children: [
                Directionality(textDirection: TextDirection.ltr, child: Row(children: [
                  Text(_time(value.position), style: TextStyle(fontSize: compact ? 13 : 15)),
                  Expanded(child: SliderTheme(data: SliderTheme.of(context).copyWith(trackHeight: 5, thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8), overlayShape: const RoundSliderOverlayShape(overlayRadius: 18), activeTrackColor: AppColors.primary, thumbColor: AppColors.primary, inactiveTrackColor: Colors.white24, overlayColor: AppColors.primary.withValues(alpha: .2)), child: Slider(value: position, max: duration > 0 ? duration.toDouble() : 1, activeColor: AppColors.primary, onChanged: duration <= 0 ? null : (v) { c.seekTo(Duration(milliseconds: v.toInt())); _armHide(); }))),
                  Text(_time(value.duration), style: TextStyle(fontSize: compact ? 13 : 15)),
                ])),
                Row(children: [
                  IconButton(iconSize: compact ? 26 : 32, tooltip: '۱۰ ثانیه عقب', onPressed: () => _seek(-10), icon: const Icon(Icons.replay_10)),
                  IconButton(focusNode: _playFocus, autofocus: true, iconSize: compact ? 42 : 50, tooltip: 'پخش / توقف', onPressed: _toggle, icon: Icon(value.isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill)),
                  IconButton(iconSize: compact ? 26 : 32, tooltip: '۱۰ ثانیه جلو', onPressed: () => _seek(10), icon: const Icon(Icons.forward_10)),
                  const Spacer(),
                  if (widget.nextAvailable) if (compact) IconButton(tooltip: 'قسمت بعدی', icon: const Icon(Icons.skip_next), onPressed: _nextEpisode) else TextButton.icon(icon: const Icon(Icons.skip_next), label: const Text('قسمت بعدی'), onPressed: _nextEpisode),
                  if (sources.length > 1) if (compact) IconButton(tooltip: 'کیفیت و نسخه صوتی', icon: const Icon(Icons.high_quality), onPressed: () => _tvOptions<String>('کیفیت و نسخه صوتی', sources.map((s) => s['url'].toString()).toSet().toList(), (url) => _sourceLabel(sources.firstWhere((s) => s['url'].toString() == url)), _activeUrl, _switchSource)) else TextButton.icon(icon: const Icon(Icons.high_quality), label: const Text('کیفیت'), onPressed: () => _tvOptions<String>('کیفیت و نسخه صوتی', sources.map((s) => s['url'].toString()).toSet().toList(), (url) => _sourceLabel(sources.firstWhere((s) => s['url'].toString() == url)), _activeUrl, _switchSource)),
                  if (_subtitleUrl.isNotEmpty) IconButton(tooltip: _captionsEnabled ? 'خاموش کردن زیرنویس' : 'روشن کردن زیرنویس', icon: Icon(_captionsEnabled ? Icons.closed_caption : Icons.closed_caption_off, color: _captionsEnabled ? AppColors.primary : null), onPressed: () { setState(() => _captionsEnabled = !_captionsEnabled); _prefs?.setBool('filmcase_captions_enabled',_captionsEnabled); _show(); }),
                  if (_subtitleUrl.isNotEmpty) IconButton(tooltip: 'تنظیمات زیرنویس', icon: const Icon(Icons.subtitles), onPressed: () async { _dialogOpen = true; try { await _captionSettings(); } finally { _dialogOpen = false; if (mounted) _show(); } }),
                  Tooltip(message: 'سرعت پخش', child: TextButton(style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6), minimumSize: const Size(44, 48)), onPressed: () => _tvOptions<double>('سرعت پخش', [.5,.75,1,1.25,1.5,2], (s) => s.toString() + 'x', _speed, (s) async { await c.setPlaybackSpeed(s); if (mounted) setState(() => _speed = s); }), child: Text(_speed.toString() + 'x'))),
                  IconButton(tooltip: 'نسبت تصویر', icon: const Icon(Icons.aspect_ratio), onPressed: () { setState(() => _fit = _fit == BoxFit.contain ? BoxFit.cover : BoxFit.contain); _show(); }),
                  IconButton(tooltip: 'تایمر خواب', icon: const Icon(Icons.timer_outlined), onPressed: () => _tvOptions<int>('تایمر خواب', [0,15,30,45,60], (m) => m == 0 ? 'خاموش' : m.toString() + ' دقیقه', _sleepMinutes, _setSleep)),
                ]),
              ])),
            ],
          ]);
        },
      ),
    ),
  );
  }

  Widget _playerErrorView() {
    final alternatives = widget.sources.where((s)=>s['url']?.toString()!=_activeUrl&&s['access_mode']!='paid'&&s['playable']!=false&&s['url']?.toString().isNotEmpty==true&&FamilyMode.canPlay(s['url'].toString())).take(6).toList();
    if (TvDevice.active) {
      if (_loading) return const Scaffold(backgroundColor: Colors.black, body: Center(child: CircularProgressIndicator()));
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(32), child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.error_outline, color: AppColors.primary, size: 52),
          const SizedBox(height: 12),
          Text(_error ?? 'ویدیو در دسترس نیست', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 18),
          TvFocusTile(autofocus: true, onPressed: _retryPlayback, child: Container(width: 240, height: 50, alignment: Alignment.center, decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)), child: const Text('تلاش مجدد', style: TextStyle(color: AppColors.onPrimary, fontWeight: FontWeight.w800, fontSize: 16)))),
          const SizedBox(height: 14),
          for (final source in alternatives) Padding(padding: const EdgeInsets.only(bottom: 8), child: TvFocusTile(onPressed: () => _switchSource(source['url'].toString()), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12), child: Text(_sourceLabel(source))))),
          const SizedBox(height: 8),
          TvFocusTile(onPressed: () { if (Navigator.of(context).canPop()) Navigator.of(context).pop(); else context.go('/home'); }, child: const Padding(padding: EdgeInsets.symmetric(horizontal: 22, vertical: 12), child: Text('بازگشت'))),
        ]))),
      );
    }
    return Scaffold(backgroundColor: Colors.black, appBar: AppBar(backgroundColor: Colors.black),
      body: Center(child: _loading ? const CircularProgressIndicator() : Padding(
        padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_error ?? 'ویدیو در دسترس نیست', textAlign: TextAlign.center),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: _retryPlayback, child: const Text('تلاش مجدد')),
          if(!FamilyMode.enabled.value)TextButton(onPressed:()=>showPlaybackReport(context,widget.title,widget.slug),child:const Text('گزارش مشکل پخش')),
          for (final source in alternatives)
            TextButton(onPressed: () => _switchSource(source['url'].toString()), child: Text(_sourceLabel(source))),
        ]))));
  }

  @override
  Widget build(BuildContext context) {
    final c = _vp;
    if (_loading || _error != null || c == null) {
      return _playerErrorView();
    }
    if (TvDevice.active) return _tvPlayer(c);
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(child: ValueListenableBuilder<VideoPlayerValue>(
        valueListenable: c,
        builder: (context, value, _) {
          final duration = value.duration.inMilliseconds;
          final position = (_scrub ?? value.position.inMilliseconds.toDouble()).clamp(0.0, duration.toDouble()).toDouble();
          final caption = _captionAt(value.position);
          final sources = widget.sources.where((s) => (s['url']?.toString() ?? '').isNotEmpty && FamilyMode.canPlay(s['url'].toString()) && s['access_mode'] != 'paid' && s['playable'] != false).toList();
          final current = sources.where((s) => s['url']?.toString() == _activeUrl);
          final quality = current.isEmpty ? '' : (current.first['quality_label'] ?? current.first['quality'] ?? '').toString();
          return Stack(fit: StackFit.expand, children: [
            Center(child: ClipRect(child: SizedBox.expand(child: FittedBox(
              fit: _fit, child: SizedBox(width: value.size.width, height: value.size.height, child: c.video()),
            )))),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () { if (!_locked) { if (_controls && value.isPlaying) { setState(() => _controls = false); } else { _show(); } } },
              onDoubleTapDown: (details) { if (!_locked) _seek(details.localPosition.dx < MediaQuery.sizeOf(context).width / 2 ? -10 : 10); },
              onDoubleTap: () {},
            ),
            if (_controls && !_locked) const IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
              begin: Alignment.topCenter,end: Alignment.bottomCenter,colors:[Colors.black87,Colors.transparent,Colors.transparent,Colors.black87],stops:[0,.28,.65,1],
            )))),
            if (caption.isNotEmpty) Positioned(left: 20,right: 20,bottom: _controls && !_locked ? 126 : 28,child: IgnorePointer(child:Center(child:Container(
              padding:const EdgeInsets.symmetric(horizontal:8,vertical:4),color:_captionBackground?Colors.black87:Colors.transparent,
              child:Text(caption,textAlign:TextAlign.center,style:TextStyle(fontFamily:'Vazirmatn',fontSize:_captionSize,color:_captionColor,shadows:const [Shadow(color:Colors.black,blurRadius:4)])),
            )))),
            if (value.isBuffering) const Center(child:CircularProgressIndicator(color:_accent)),
            if (_locked) Positioned(top:12,right:12,child:_roundControl(Icons.lock,'باز کردن قفل',(){setState(()=>_locked=false);_show();})),
            if (_controls && !_locked) ...[
              Positioned(top:8,right:12,left:12,child:Row(children:[
                _roundControl(Icons.arrow_forward,'بازگشت',()=>Navigator.of(context).maybePop()),
                const SizedBox(width:10),
                Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Text(widget.title??'فیلم کیس',maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:16)),
                  if(quality.isNotEmpty)Text(quality,style:const TextStyle(color:_accent,fontSize:12)),
                ])),
                if(c.audioTracks.isNotEmpty||c.subtitleTracks.isNotEmpty)_roundControl(Icons.audiotrack,'ترک‌های داخلی',_tracks),
                _roundControl(Icons.lock_open,'قفل صفحه',(){_hide?.cancel();setState(()=>_locked=true);}),
              ])),
              if(!value.isBuffering) Center(child:Row(mainAxisSize:MainAxisSize.min,textDirection:TextDirection.ltr,children:[
                _roundControl(Icons.replay_10,'۱۰ ثانیه عقب',()=>_seek(-10),size:36),
                const SizedBox(width:22),
                _roundControl(value.isPlaying?Icons.pause:Icons.play_arrow,'پخش / توقف',_toggle,size:46,primary:true),
                const SizedBox(width:22),
                _roundControl(Icons.forward_10,'۱۰ ثانیه جلو',()=>_seek(10),size:36),
              ])),
              Align(alignment:Alignment.bottomCenter,child:Padding(padding:const EdgeInsets.fromLTRB(12,4,12,10),child:Column(mainAxisSize:MainAxisSize.min,children:[
                Directionality(textDirection:TextDirection.ltr,child:Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
                  Text(_time(Duration(milliseconds:position.toInt())),style:const TextStyle(fontSize:12,fontWeight:FontWeight.bold)),
                  Text('-'+_time(Duration(milliseconds:(duration-position).round())),style:const TextStyle(fontSize:12,color:Colors.white70)),
                ])),
                Directionality(textDirection:TextDirection.ltr,child:SliderTheme(data:SliderTheme.of(context).copyWith(trackHeight:5,thumbShape:const RoundSliderThumbShape(enabledThumbRadius:8),overlayShape:const RoundSliderOverlayShape(overlayRadius:18),activeTrackColor:_accent,thumbColor:_accent,inactiveTrackColor:Colors.white24,overlayColor:_accent.withValues(alpha:.2)),child:Slider(value:position,max:duration>0?duration.toDouble():1,activeColor:_accent,inactiveColor:Colors.white24,
                  onChangeStart:duration<=0?null:(v){_hide?.cancel();setState(()=>_scrub=v);},
                  onChanged:duration<=0?null:(v)=>setState(()=>_scrub=v),
                  onChangeEnd:duration<=0?null:(v)async{try{await c.seekTo(Duration(milliseconds:v.toInt()));}finally{if(mounted){setState(()=>_scrub=null);_show();}}},
                ))),
                Row(children:[
                  Expanded(child:SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
                    if(widget.nextAvailable)_tool(Icons.skip_next,'قسمت بعدی',_nextEpisode),
                    if(sources.length>1)_tool(Icons.high_quality,quality.isEmpty?'کیفیت':quality,()=>_mobileOptions<String>('کیفیت و نسخه صوتی',sources.map((s)=>s['url'].toString()).toSet().toList(),(url)=>_sourceLabel(sources.firstWhere((s)=>s['url'].toString()==url)),_activeUrl,_switchSource)),
                    if(_subtitleUrl.isNotEmpty)_tool(_captionsEnabled?Icons.closed_caption:Icons.closed_caption_off,'زیرنویس',(){setState(()=>_captionsEnabled=!_captionsEnabled);_prefs?.setBool('filmcase_captions_enabled',_captionsEnabled);_show();},active:_captionsEnabled),
                    if(_subtitleUrl.isNotEmpty)_tool(Icons.subtitles_outlined,'تنظیم زیرنویس',()async{_dialogOpen=true;try{await _captionSettings();}finally{_dialogOpen=false;if(mounted)_show();}}),
                    _tool(Icons.speed,_speed.toString()+'x',()=>_mobileOptions<double>('سرعت پخش',[.5,.75,1,1.25,1.5,1.75,2],(v)=>v.toString()+'x',_speed,(v)async{await c.setPlaybackSpeed(v);if(mounted)setState(()=>_speed=v);})),
                    _tool(Icons.aspect_ratio,'اندازه تصویر',()=>_mobileOptions<BoxFit>('اندازه تصویر',[BoxFit.contain,BoxFit.cover,BoxFit.fill],(v)=>v==BoxFit.contain?'اندازه اصلی':v==BoxFit.cover?'پر کردن صفحه':'کشیده',_fit,(v)=>setState(()=>_fit=v))),
                    _tool(Icons.timer_outlined,_sleepMinutes>0?_sleepMinutes.toString()+' دقیقه':'تایمر',()=>_mobileOptions<int>('تایمر خواب',[0,15,30,45,60],(v)=>v==0?'خاموش':v.toString()+' دقیقه',_sleepMinutes,_setSleep),active:_sleepMinutes>0),
                    _tool(Icons.open_in_new,'پخش در برنامه دیگر',_externalPlayerSheet),
                  ]))),
                  _roundControl(_full?Icons.fullscreen_exit:Icons.fullscreen,'تمام صفحه',_fullscreen),
                ]),
              ]))),
            ],
          ]);
        },
      )),
    );
  }
  Widget _roundControl(IconData icon,String hint,VoidCallback action,{double size=24,bool primary=false})=>IconButton.filled(
    style:IconButton.styleFrom(backgroundColor:primary?_accent:Colors.black54,foregroundColor:primary?Colors.black:Colors.white,padding:EdgeInsets.all(primary?15:9)),
    tooltip:hint,onPressed:action,icon:Icon(icon,size:size),
  );
  Widget _tool(IconData icon,String label,VoidCallback action,{bool active=false})=>Padding(padding:const EdgeInsetsDirectional.only(end:4),child:InkWell(borderRadius:BorderRadius.circular(12),onTap:action,child:Container(constraints:const BoxConstraints(minWidth:48,minHeight:48),padding:const EdgeInsets.symmetric(horizontal:10,vertical:7),decoration:BoxDecoration(color:Colors.black54,borderRadius:BorderRadius.circular(12)),child:Column(mainAxisSize:MainAxisSize.min,children:[
    Icon(icon,size:22,color:active?_accent:Colors.white),const SizedBox(height:3),Text(label,style:TextStyle(fontSize:10,color:active?_accent:Colors.white70)),
  ]))));
  Future<void> _externalPlayerSheet() async {
    if (_dialogOpen) return;
    _hide?.cancel();
    _dialogOpen = true;
    const options = <(String, String)>[
      ('MX Player', 'com.mxtech.videoplayer.ad'),
      ('MX Player Pro', 'com.mxtech.videoplayer.pro'),
      ('پخش‌کننده پیش‌فرض گوشی', ''),
    ];
    try {
      if (!mounted) return;
      final choice = await showModalBottomSheet<int>(
        context: context,
        isScrollControlled: true,
        backgroundColor: const Color(0xFF171717),
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Padding(padding: EdgeInsets.all(12), child: Text('پخش در برنامه دیگر', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            for (var i = 0; i < options.length; i++)
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                leading: const Icon(Icons.play_circle_outline, color: _accent),
                title: Text(options[i].$1),
                onTap: () => Navigator.pop(ctx, i),
              ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Text('برنامه دیگر باید روی گوشی نصب باشد. زیرنویس و سربرگ‌های ویژه در پخش‌کننده بیرونی در دسترس نیستند.', style: TextStyle(fontSize: 11.5, color: Colors.white60, height: 1.7)),
            ),
          ]),
        ),
      );
      if (choice == null || !mounted) return;
      await _launchExternal(options[choice].$2, options[choice].$1);
    } finally {
      _dialogOpen = false;
      if (mounted) _show();
    }
  }

  Future<void> _launchExternal(String package, String label) async {
    final raw = _activeUrl;
    final uri = Uri.tryParse(raw);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('این لینک در برنامه دیگر قابل پخش نیست')));
      return;
    }
    final rest = raw.substring(raw.indexOf('://') + 3);
    final title = Uri.encodeComponent(widget.title ?? 'Filmcase');
    final intent = package.isEmpty
        ? 'intent://$rest#Intent;scheme=${uri.scheme};S.title=$title;end'
        : 'intent://$rest#Intent;scheme=${uri.scheme};package=$package;S.title=$title;end';
    var opened = false;
    try {
      opened = await launchUrl(Uri.parse(intent), mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(package.isEmpty ? 'پخش‌کننده‌ای پیدا نشد' : '$label روی این گوشی نصب نیست. می‌توانید از کافه‌بازار نصب کنید.'),
        action: package.isEmpty ? null : SnackBarAction(label: 'کافه‌بازار', onPressed: () => launchUrl(Uri.parse('https://cafebazaar.ir/app/?id=$package'), mode: LaunchMode.externalApplication)),
      ));
    }
  }

  Future<void> _mobileOptions<T>(String title,List<T> values,String Function(T) label,T current,FutureOr<void> Function(T) apply)async{
    _hide?.cancel();_dialogOpen=true;
    try{
      final choice=await showModalBottomSheet<T>(context:context,isScrollControlled:true,backgroundColor:const Color(0xFF171717),showDragHandle:true,builder:(ctx)=>SafeArea(child:ListView(shrinkWrap:true,padding:const EdgeInsets.fromLTRB(16,0,16,16),children:[
        Padding(padding:const EdgeInsets.all(12),child:Text(title,style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold))),
        for(final v in values)ListTile(shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12)),selected:v==current,selectedTileColor:AppColors.softPrimary,selectedColor:_accent,title:Text(label(v)),trailing:v==current?const Icon(Icons.check_circle,color:_accent):null,onTap:()=>Navigator.pop(ctx,v)),
      ])));
      if(mounted&&choice!=null)await apply(choice);
    }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('اعمال تنظیمات پخش ناموفق بود')));}
    finally{_dialogOpen=false;if(mounted)_show();}
  }
}

class _CaptionCue {
  const _CaptionCue(this.start, this.end, this.text);
  final Duration start, end;
  final String text;
}

List<_CaptionCue> _parseCaptions(String input) {
  final result = <_CaptionCue>[];
  final timestamp = RegExp(r'(?:(\d+):)?(\d{2}):(\d{2})[,.](\d{3})');
  Duration? parse(String value) {
    final m = timestamp.firstMatch(value);
    if (m == null) return null;
    return Duration(hours: int.parse(m[1] ?? '0'), minutes: int.parse(m[2]!), seconds: int.parse(m[3]!), milliseconds: int.parse(m[4]!));
  }
  for (final block in input.replaceAll('\r\n', '\n').split(RegExp(r'\n\s*\n'))) {
    final lines = block.split('\n');
    final i = lines.indexWhere((line) => line.contains('-->'));
    if (i < 0 || i + 1 >= lines.length) continue;
    final parts = lines[i].split('-->');
    if (parts.length != 2) continue;
    final start = parse(parts[0]), end = parse(parts[1]);
    if (start == null || end == null || end <= start) continue;
    final text = lines.skip(i + 1).join('\n').replaceAll(RegExp(r'<[^>]*>'), '').trim();
    if (text.isNotEmpty) result.add(_CaptionCue(start, end, text));
  }
  return result;
}

