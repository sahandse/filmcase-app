import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import '../models/title_item.dart';
import '../theme/app_theme.dart';
import '../utils/persian_utils.dart';

class PlayerScreen extends StatefulWidget {
  final TitleItem item;
  final String? customUrl;
  final String? customTitle;

  const PlayerScreen({
    super.key,
    required this.item,
    this.customUrl,
    this.customTitle,
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _hasError = false;
  String _errorMessage = '';
  bool _showControls = true;
  double _playbackSpeed = 1.0;

  String? get _resolvedUrl {
    if (widget.customUrl != null && widget.customUrl!.isNotEmpty) {
      return widget.customUrl;
    }
    for (final key in ['dubbed', 'subtitled']) {
      final list = widget.item.groups[key] ?? [];
      for (final v in list) {
        if (v.streamUrl != null && v.streamUrl!.isNotEmpty) return v.streamUrl;
        if (v.downloadUrl != null && v.downloadUrl!.isNotEmpty) return v.downloadUrl;
      }
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
      DeviceOrientation.portraitUp,
    ]);
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    final url = _resolvedUrl;
    if (url == null || url.isEmpty) {
      setState(() {
        _hasError = true;
        _errorMessage = 'لینک پخش برای این اثر ثبت نشده است.';
      });
      return;
    }

    try {
      final ctrl = VideoPlayerController.networkUrl(Uri.parse(url));
      _controller = ctrl;
      await ctrl.initialize();
      ctrl.addListener(() {
        if (mounted) setState(() {});
      });
      await ctrl.play();
      if (mounted) {
        setState(() {
          _isInitialized = true;
          _hasError = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasError = true;
          _errorMessage = 'امکان پخش مستقیم در برنامه وجود ندارد. می‌توانید در پخش‌کننده دستگاه باز کنید.';
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  void _togglePlayPause() {
    final ctrl = _controller;
    if (ctrl == null || !_isInitialized) return;
    setState(() {
      if (ctrl.value.isPlaying) {
        ctrl.pause();
      } else {
        ctrl.play();
      }
    });
  }

  void _seekBy(int seconds) {
    final ctrl = _controller;
    if (ctrl == null || !_isInitialized) return;
    final pos = ctrl.value.position + Duration(seconds: seconds);
    final clamped = pos < Duration.zero
        ? Duration.zero
        : (pos > ctrl.value.duration ? ctrl.value.duration : pos);
    ctrl.seekTo(clamped);
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final str = h > 0 ? '$h:$m:$s' : '$m:$s';
    return PersianUtils.toPersianDigits(str);
  }

  @override
  Widget build(BuildContext context) {
    final titleText = widget.customTitle ?? widget.item.displayName;
    final ctrl = _controller;
    final url = _resolvedUrl;

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () => setState(() => _showControls = !_showControls),
        behavior: HitTestBehavior.opaque,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Video Surface
            if (_isInitialized && ctrl != null)
              Center(
                child: AspectRatio(
                  aspectRatio: ctrl.value.aspectRatio > 0 ? ctrl.value.aspectRatio : 16 / 9,
                  child: VideoPlayer(ctrl),
                ),
              )
            else if (widget.item.backdrop != null || widget.item.poster != null)
              Image.network(
                widget.item.backdrop ?? widget.item.poster!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),

            if (!_isInitialized && !_hasError)
              Container(
                color: Colors.black54,
                child: const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: AppTheme.primary),
                      SizedBox(height: 12),
                      Text(
                        'در حال بارگذاری ویدیو...',
                        style: TextStyle(color: Colors.white, fontFamily: AppTheme.fontFamily),
                      ),
                    ],
                  ),
                ),
              ),

            if (_hasError)
              Container(
                color: Colors.black87,
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline_rounded, color: AppTheme.primary, size: 52),
                      const SizedBox(height: 12),
                      Text(
                        _errorMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 14, fontFamily: AppTheme.fontFamily),
                      ),
                      if (url != null) ...[
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
                          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary, foregroundColor: Colors.black),
                          icon: const Icon(Icons.open_in_new_rounded),
                          label: const Text('باز کردن در پخش‌کننده دستگاه', style: TextStyle(fontFamily: AppTheme.fontFamily, fontWeight: FontWeight.w800)),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

            // Overlay Controls
            if (_showControls) ...[
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.black87, Colors.transparent],
                    ),
                  ),
                  child: SafeArea(
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        Expanded(
                          child: Text(
                            titleText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800, fontFamily: AppTheme.fontFamily),
                          ),
                        ),
                        if (url != null)
                          IconButton(
                            icon: const Icon(Icons.open_in_new_rounded, color: Colors.white70),
                            tooltip: 'پخش‌کننده خارجی',
                            onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              if (_isInitialized && ctrl != null)
                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        iconSize: 38,
                        color: Colors.white,
                        icon: const Icon(Icons.replay_10_rounded),
                        onPressed: () => _seekBy(-10),
                      ),
                      const SizedBox(width: 24),
                      Container(
                        decoration: const BoxDecoration(color: AppTheme.primary, shape: BoxShape.circle),
                        child: IconButton(
                          iconSize: 42,
                          color: Colors.black,
                          icon: Icon(ctrl.value.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                          onPressed: _togglePlayPause,
                        ),
                      ),
                      const SizedBox(width: 24),
                      IconButton(
                        iconSize: 38,
                        color: Colors.white,
                        icon: const Icon(Icons.forward_10_rounded),
                        onPressed: () => _seekBy(10),
                      ),
                    ],
                  ),
                ),

              if (_isInitialized && ctrl != null)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Colors.black87, Colors.transparent],
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          VideoProgressIndicator(
                            ctrl,
                            allowScrubbing: true,
                            colors: const VideoProgressColors(
                              playedColor: AppTheme.primary,
                              bufferedColor: Colors.white30,
                              backgroundColor: Colors.white12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${_formatDuration(ctrl.value.position)} / ${_formatDuration(ctrl.value.duration)}',
                                style: const TextStyle(color: Colors.white70, fontSize: 12, fontFamily: AppTheme.fontFamily),
                              ),
                              TextButton(
                                onPressed: () {
                                  final speeds = [1.0, 1.25, 1.5, 2.0, 0.75];
                                  final next = speeds[(speeds.indexOf(_playbackSpeed) + 1) % speeds.length];
                                  ctrl.setPlaybackSpeed(next);
                                  setState(() => _playbackSpeed = next);
                                },
                                child: Text(
                                  '${PersianUtils.toPersianDigits(_playbackSpeed.toString())}x',
                                  style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w800),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
