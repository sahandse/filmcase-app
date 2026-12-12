import 'source_selection.dart';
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
import 'playback_engine.dart';
import '../history/watch_history.dart';
import '../tv/tv_catalog.dart';
import '../../core/family/family_mode.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key, this.url, this.title, this.sources = const [], this.mediaKey, this.slug, this.poster,this.nextAvailable=false,this.baseTitle,this.episodeLabel});
  final String? url;
  final String? title;
  final String? mediaKey;
  final String? slug;
  final String? poster;
  final bool nextAvailable;
  final String? baseTitle, episodeLabel;
  final List<Map<String, dynamic>> sources;
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> with WidgetsBindingObserver {
  FilmcasePlaybackEngine? _vp;
  final _remoteFocus = FocusNode(debugLabel: 'TV player');
  final _playFocus = FocusNode(debugLabel: 'TV play');
  bool _dialogOpen = false;
  SharedPreferences? _prefs;
  Timer? _hide, _sleep, _save;
  String? _error;
  bool _controls = true, _locked = false, _loading = true, _full = false;
  BoxFit _fit = BoxFit.contain;
  double _speed = 1;
  int _generation = 0;
  int _sleepMinutes = 0;
  late String _activeUrl = widget.url ?? '';
  bool _captionsEnabled = false;
  List<PlayerTrackChoice> _audio = const [], _subtitles = const [], _quality = const [];
  bool _lateTracksChecked = false;
  List<Map<String,dynamic>> get _sources => widget.sources.where((source) {
    final url = catalogueStreamUrl(source);
    return url != null && canUsePlaybackSource(source) && FamilyMode.canPlay(url);
  }).toList();
  bool get _hasAudioOptions => _audio.length > 1 || _audioSources.length > 1;
  bool get _hasSubtitleOptions => _subtitleUrl.isNotEmpty || _subtitles.isNotEmpty;
  Map<String,Map<String,dynamic>> get _audioSources {
    final byVersion=<String,Map<String,dynamic>>{};
    for (final source in _sources) {
      final label=playbackAudioVersion(source);
      if(label!=null && (!byVersion.containsKey(label) || source['url']==_activeUrl)) {
        byVersion[label]=source;
      }
    }
    return byVersion;
  }

  Future<void> _refreshTracks(FilmcasePlaybackEngine c) async {
    final audio = await c.audioTracks().catchError((Object _) => const <PlayerTrackChoice>[]);
    final quality = await c.videoTracks().catchError((Object _) => const <PlayerTrackChoice>[]);
    if (!mounted || !identical(c, _vp)) return;
    setState(() {
      _audio=audio;
      _quality=quality;
      _subtitles=c.subtitleTracks();
    });
  }

  Future<void> _openTrackMenu(String kind, {required bool tv}) async {
    final c = _vp;
    if (c == null) return;
    await _refreshTracks(c);
    if (!mounted || !identical(c, _vp)) return;
    final options = <String, ({String label, FutureOr<void> Function() apply})>{};
    var selected = '';
    if (kind == 'کیفیت') {
      for (final choice in _quality) {
        final key='track:${choice.id}';
        options[key]=(label:choice.label,apply:()=>c.selectVideoQuality(choice.id));
        if(choice.id==c.selectedVideoTrack) selected=key;
      }
      for (final source in _sources) {
        final url = catalogueStreamUrl(source)!;
        if (_quality.isNotEmpty && url == _activeUrl) continue;
        final key='source:$url';
        options[key]=(label:_sourceLabel(source),apply:()=>_switchSource(url));
        if(url==_activeUrl) selected=key;
      }
    } else if (kind == 'صدا') {
      if (_audio.length > 1) {
        for (final choice in _audio) {
          final key='track:${choice.id}';
          options[key]=(label:choice.label,apply:()=>c.selectAudio(choice.id));
          if(choice.selected) selected=key;
        }
      }
      if (_audioSources.length > 1) {
        for (final entry in _audioSources.entries) {
          final url=catalogueStreamUrl(entry.value)!;
          final key='source:$url';
          options[key]=(label:entry.key,apply:()=>_switchSource(url));
          if(url==_activeUrl && selected.isEmpty) selected=key;
        }
      }
    } else {
      options['off']=(label:'خاموش',apply:() async {
        await c.selectSubtitle(null);
        if (!mounted || !identical(c,_vp)) return;
        setState(()=>_captionsEnabled=false);
        await _prefs?.setBool('filmcase_captions_enabled',false);
      });
      selected='off';
      if (_subtitleUrl.isNotEmpty) {
        options['external']=(label:'زیرنویس همراه لینک',apply:() async {
          await c.selectSubtitle(null);
          if (!mounted || !identical(c,_vp)) return;
          setState(()=>_captionsEnabled=true);
          await _prefs?.setBool('filmcase_captions_enabled',true);
        });
        if (_captionsEnabled) selected='external';
      }
      for (final choice in _subtitles) {
        final key='track:${choice.id}';
        options[key]=(label:choice.label,apply:() async {
          await c.selectSubtitle(choice.id);
          if (!mounted || !identical(c,_vp)) return;
          setState(()=>_captionsEnabled=false);
          await _prefs?.setBool('filmcase_captions_enabled',false);
        });
        if(choice.selected && !_captionsEnabled) selected=key;
      }
    }
    if (options.isEmpty) return;
    final values=options.keys.toList();
    String label(String key)=>options[key]!.label;
    Future<void> apply(String key) async {
      if (!identical(c,_vp)) return;
      try {
        await options[key]!.apply();
        await _refreshTracks(c);
      } catch (_) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content:Text('انتخاب این گزینه ممکن نشد.')));
      }
    }
    if(tv) {
      await _tvOptions(kind,values,label,selected,apply);
    } else {
      await _mobileOptions(kind,values,label,selected,apply);
    }
  }
  double _captionSize = 18;
  Color _captionColor = Colors.white;
  bool _captionBackground = true;
  List<_CaptionCue> _captions = [];
  int _captionSecondMs=-1;
  List<_CaptionCue>? _cachedCaptionList;
  String _cachedCaption='';
  String _captionAt(Duration position){
    if(!_captionsEnabled)return '';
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
  Future<void> _retryPlayback() async {
    if(_recovering||_loading||!FamilyMode.canPlay(_activeUrl))return;
    _recovering=true;
    final position=_vp?.value.position??_lastPlaybackPosition;
    try{await _init(resumeAt:position);}finally{_recovering=false;}
  }
  Future<void> _nextEpisode() async {
    if(_nextRequested||!widget.nextAvailable||!mounted||!FamilyMode.canPlay(_activeUrl))return;
    _nextRequested=true;
    _persist();
    await _vp?.pause();
    if(mounted)context.pop('next_episode');
  }
  static const _accent = Color(0xFFFF8A00);
  String get _subtitleUrl {
    for (final source in widget.sources) {
      if (source['url']?.toString() == _activeUrl) return (source['subtitle_url'] ?? source['subtitleUrl'] ?? '').toString();
    }
    return '';
  }
  String _sourceLabel(Map<String, dynamic> s) => [mediaQualityLabel(s), mediaVersionLabel(s), mediaSizeLabel(s)].where((v) => v != null && v.toString().isNotEmpty).join(' • ');
  String get _key => 'filmcase_position_${base64Url.encode(utf8.encode(widget.mediaKey ?? widget.url ?? ''))}';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (TvDevice.active) SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _init();
  }

  Future<void> _init({Duration? resumeAt, bool autoPlay = true}) async {
    if(!mounted||_disposed)return;
    final generation = ++_generation;
    ++_captionGeneration;
    _captions=[];
    _audio=const []; _subtitles=const []; _quality=const []; _lateTracksChecked=false;
    _save?.cancel(); _hide?.cancel();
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
        controller = FilmcasePlaybackEngine(uri, hls:isHlsMedia({'url':url})||source.any(isHlsMedia));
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
      }
      await controller.setPlaybackSpeed(_speed);
      if (!mounted || generation != _generation || !FamilyMode.canPlay(url)) { await controller.dispose(); return; }
      _prefs = prefs;
      _captionSize = (prefs.getDouble('filmcase_caption_size') ?? 18).clamp(12.0, 32.0).toDouble();
      _captionColor = Color(prefs.getInt('filmcase_caption_color') ?? 0xFFFFFFFF);
      _captionBackground = prefs.getBool('filmcase_caption_background') ?? true;
      _captionsEnabled = prefs.getBool('filmcase_captions_enabled') ?? false;
      _vp = controller;
      controller.addListener(_onVideo);
      setState(() => _loading = false);
      if (_captionsEnabled && _subtitleUrl.isNotEmpty) await controller.selectSubtitle(null);
      if (autoPlay) await controller.play();
      unawaited(_refreshTracks(controller));
      _loadCaptions();
      if (!mounted || generation != _generation) return;
      _save?.cancel();
      _save = Timer.periodic(const Duration(seconds: 10), (_) => _persist());
      _armHide();
    } catch (error) {
      final denied=isPlaybackAccessDenied(error);
      final hls=isHlsMedia({'url':_activeUrl})||widget.sources.any((s)=>s['url']?.toString()==_activeUrl&&isHlsMedia(s));
      if (_vp == controller) {
        controller?.removeListener(_onVideo);
        _vp = null;
      }
      await controller?.dispose();
      if (mounted && generation == _generation) setState(() {
        _loading = false;
        _error = denied
            ? 'سرویس ویدیو دسترسی به این لینک را رد کرد. به جزئیات برگردید و لینک دیگری انتخاب کنید.'
            : hls
                ? 'فهرست یا قطعه‌های پخش آنلاین HLS در دسترس نبود. پیوند دیگری را امتحان کنید.'
                : 'پخش ویدیو ناموفق بود. اتصال یا فایل را بررسی کنید.';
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
          SwitchListTile(title: const Text('پس‌زمینه تیره'), value: _captionBackground, onChanged: (v) {update(() => _captionBackground = v); setState(() {});}),
        ],
      ))),
    ));
    _prefs?.setDouble('filmcase_caption_size', _captionSize);
    _prefs?.setInt('filmcase_caption_color', _captionColor.toARGB32());
    _prefs?.setBool('filmcase_caption_background', _captionBackground);
    if (mounted) _show();
  }

  void _onVideo() {
    if (!mounted||_disposed) return;
    final value=_vp?.value;
    if(value!=null&&value.isInitialized&&!value.hasError) {
      _lastPlaybackPosition=value.position;
      if (!_lateTracksChecked && value.position >= const Duration(seconds: 1) && _vp != null) {
        _lateTracksChecked=true;
        unawaited(_refreshTracks(_vp!));
      }
    }
    if (_vp?.value.hasError == true && _error==null) {
      setState(() => _error = isPlaybackAccessDenied(value?.errorDescription)
          ? 'سرویس ویدیو دسترسی به ادامهٔ پخش را رد کرد. پیوند دیگری را امتحان کنید.'
          : 'پخش متوقف شد. دوباره تلاش کنید.');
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
      unawaited(WatchHistory.record(prefs, {'key': widget.mediaKey, 'slug': widget.slug, 'title': widget.baseTitle ?? widget.title, if(widget.episodeLabel!=null) 'episode_label':widget.episodeLabel, 'poster': widget.poster, 'position': pos, 'duration': duration, 'completed': pos >= duration - 5000, 'stream_url': safeUri!=null && safeUri.scheme=='https' && safeUri.host.isNotEmpty && !safeUri.hasQuery && !safeUri.hasFragment && safeUri.userInfo.isEmpty ? _activeUrl : null}));
    }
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
      if (mounted && !_dialogOpen && _vp?.value.isPlaying == true && !_locked) {
        setState(() => _controls = false);
        if (TvDevice.active) _remoteFocus.requestFocus();
      }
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
    _disposed=true;
    ++_generation;
    ++_captionGeneration;
    WidgetsBinding.instance.removeObserver(this);
    _persist();
    _hide?.cancel(); _sleep?.cancel(); _save?.cancel();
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
        WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted && _controls) _playFocus.requestFocus(); });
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
    final previous = FocusManager.instance.primaryFocus;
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
      if (mounted) {
        _show();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if(mounted && previous?.context!=null && previous!.canRequestFocus)previous.requestFocus();
        });
      }
    }
  }

  Widget _tvPlayer(FilmcasePlaybackEngine c) => Scaffold(
    backgroundColor: Colors.black,
    body: Focus(
      focusNode: _remoteFocus, autofocus: true, onKeyEvent: _remoteKey,
      child: ValueListenableBuilder<VideoPlayerValue>(
        valueListenable: c,
        builder: (context, value, _) {
          final duration = value.duration.inMilliseconds;
          final position = value.position.inMilliseconds.clamp(0, duration).toDouble();
          final caption = _captionAt(value.position);
          final sources = _sources;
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
              Positioned(bottom: 20, right: 32, left: 32, child: Column(mainAxisSize: MainAxisSize.min, children: [
                Directionality(textDirection: TextDirection.ltr, child: Row(children: [
                  Text(_time(value.position)),
                  Expanded(child: Slider(value: position, max: duration > 0 ? duration.toDouble() : 1, activeColor: const Color(0xFF818CF8), onChanged: duration <= 0 ? null : (v) { c.seekTo(Duration(milliseconds: v.toInt())); _armHide(); })),
                  Text(_time(value.duration)),
                ])),
                Wrap(alignment:WrapAlignment.center,crossAxisAlignment:WrapCrossAlignment.center,children: [
                  IconButton(iconSize: 32, tooltip: '۱۰ ثانیه عقب', onPressed: () => _seek(-10), icon: const Icon(Icons.replay_10)),
                  IconButton(focusNode: _playFocus, autofocus: true, iconSize: 48, tooltip: 'پخش / توقف', onPressed: _toggle, icon: Icon(value.isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill)),
                  IconButton(iconSize: 32, tooltip: '۱۰ ثانیه جلو', onPressed: () => _seek(10), icon: const Icon(Icons.forward_10)),
                  if(widget.nextAvailable)TextButton.icon(icon:const Icon(Icons.skip_next),label:const Text('قسمت بعدی'),onPressed:_nextEpisode),
                  if (sources.length > 1 || _quality.isNotEmpty) TextButton.icon(icon: const Icon(Icons.high_quality), label: const Text('کیفیت'), onPressed: () => _openTrackMenu('کیفیت',tv:true)),
                  if (_hasAudioOptions) TextButton.icon(icon: const Icon(Icons.audiotrack), label: const Text('صدا'), onPressed: () => _openTrackMenu('صدا',tv:true)),
                  if (_hasSubtitleOptions) TextButton.icon(icon: const Icon(Icons.closed_caption), label: const Text('زیرنویس'), onPressed: () => _openTrackMenu('زیرنویس',tv:true)),
                  if (_subtitleUrl.isNotEmpty) IconButton(tooltip: 'تنظیمات زیرنویس', icon: const Icon(Icons.subtitles), onPressed: () async { _dialogOpen = true; try { await _captionSettings(); } finally { _dialogOpen = false; if (mounted) _show(); } }),
                  TextButton(onPressed: () => _tvOptions<double>('سرعت پخش', [.5,.75,1,1.25,1.5,2], (s) => s.toString() + 'x', _speed, (s) async { await c.setPlaybackSpeed(s); if (mounted) setState(() => _speed = s); }), child: Text(_speed.toString() + 'x')),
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

  @override
  Widget build(BuildContext context) {
    final c = _vp;
    if (_loading || _error != null || c == null) {
      return Scaffold(backgroundColor: Colors.black, appBar: AppBar(backgroundColor: Colors.black),
        body: Center(child: _loading ? const CircularProgressIndicator() : Padding(
          padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(_error ?? 'ویدیو در دسترس نیست', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _retryPlayback, child: const Text('تلاش مجدد')),
            for(final source in widget.sources.where((s)=>s['url']?.toString()!=_activeUrl&&s['access_mode']!='paid'&&s['playable']!=false&&s['url']?.toString().isNotEmpty==true&&FamilyMode.canPlay(s['url'].toString())).take(6))
              TextButton(onPressed:()=>_switchSource(source['url'].toString()),child:Text(_sourceLabel(source))),
          ]))));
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
          final sources = _sources;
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
                _roundControl(Icons.lock_open,'قفل صفحه',(){_hide?.cancel();setState(()=>_locked=true);}),
              ])),
              if(!value.isBuffering) Center(child:Row(mainAxisSize:MainAxisSize.min,textDirection:TextDirection.ltr,children:[
                _roundControl(Icons.replay_10,'۱۰ ثانیه عقب',()=>_seek(-10),size:32),
                const SizedBox(width:22),
                _roundControl(value.isPlaying?Icons.pause:Icons.play_arrow,'پخش / توقف',_toggle,size:46,primary:true),
                const SizedBox(width:22),
                _roundControl(Icons.forward_10,'۱۰ ثانیه جلو',()=>_seek(10),size:32),
              ])),
              Align(alignment:Alignment.bottomCenter,child:Padding(padding:const EdgeInsets.fromLTRB(12,4,12,10),child:Column(mainAxisSize:MainAxisSize.min,children:[
                Directionality(textDirection:TextDirection.ltr,child:Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
                  Text(_time(Duration(milliseconds:position.toInt())),style:const TextStyle(fontSize:12,fontWeight:FontWeight.bold)),
                  Text('-'+_time(Duration(milliseconds:(duration-position).round())),style:const TextStyle(fontSize:12,color:Colors.white70)),
                ])),
                Directionality(textDirection:TextDirection.ltr,child:SliderTheme(data:SliderTheme.of(context).copyWith(trackHeight:4,thumbShape:const RoundSliderThumbShape(enabledThumbRadius:6)),child:Slider(value:position,max:duration>0?duration.toDouble():1,activeColor:_accent,inactiveColor:Colors.white24,
                  onChangeStart:duration<=0?null:(v){_hide?.cancel();setState(()=>_scrub=v);},
                  onChanged:duration<=0?null:(v)=>setState(()=>_scrub=v),
                  onChangeEnd:duration<=0?null:(v)async{try{await c.seekTo(Duration(milliseconds:v.toInt()));}finally{if(mounted){setState(()=>_scrub=null);_show();}}},
                ))),
                Row(children:[
                  Expanded(child:SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
                    if(widget.nextAvailable)_tool(Icons.skip_next,'قسمت بعدی',_nextEpisode),
                    if(sources.length>1||_quality.isNotEmpty)_tool(Icons.high_quality,quality.isEmpty?'کیفیت':quality,()=>_openTrackMenu('کیفیت',tv:false)),
                    if(_hasAudioOptions)_tool(Icons.audiotrack,'صدا',()=>_openTrackMenu('صدا',tv:false)),
                    if(_hasSubtitleOptions)_tool(Icons.closed_caption,'زیرنویس',()=>_openTrackMenu('زیرنویس',tv:false),active:_captionsEnabled),
                    if(_subtitleUrl.isNotEmpty)_tool(Icons.subtitles_outlined,'تنظیم زیرنویس',()async{_dialogOpen=true;try{await _captionSettings();}finally{_dialogOpen=false;if(mounted)_show();}}),
                    _tool(Icons.speed,_speed.toString()+'x',()=>_mobileOptions<double>('سرعت پخش',[.5,.75,1,1.25,1.5,1.75,2],(v)=>v.toString()+'x',_speed,(v)async{await c.setPlaybackSpeed(v);if(mounted)setState(()=>_speed=v);})),
                    _tool(Icons.aspect_ratio,'اندازه تصویر',()=>_mobileOptions<BoxFit>('اندازه تصویر',[BoxFit.contain,BoxFit.cover,BoxFit.fill],(v)=>v==BoxFit.contain?'اندازه اصلی':v==BoxFit.cover?'پر کردن صفحه':'کشیده',_fit,(v)=>setState(()=>_fit=v))),
                    _tool(Icons.timer_outlined,_sleepMinutes>0?_sleepMinutes.toString()+' دقیقه':'تایمر',()=>_mobileOptions<int>('تایمر خواب',[0,15,30,45,60],(v)=>v==0?'خاموش':v.toString()+' دقیقه',_sleepMinutes,_setSleep),active:_sleepMinutes>0),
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
  Future<void> _mobileOptions<T>(String title,List<T> values,String Function(T) label,T current,FutureOr<void> Function(T) apply)async{
    _hide?.cancel();_dialogOpen=true;
    try{
      final choice=await showModalBottomSheet<T>(context:context,isScrollControlled:true,backgroundColor:const Color(0xFF171717),showDragHandle:true,builder:(ctx)=>SafeArea(child:ListView(shrinkWrap:true,padding:const EdgeInsets.fromLTRB(16,0,16,16),children:[
        Padding(padding:const EdgeInsets.all(12),child:Text(title,style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold))),
        for(final v in values)ListTile(shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12)),selected:v==current,selectedTileColor:const Color(0xFF382000),selectedColor:_accent,title:Text(label(v)),trailing:v==current?const Icon(Icons.check_circle,color:_accent):null,onTap:()=>Navigator.pop(ctx,v)),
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
