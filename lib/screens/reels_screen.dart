import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../models/title_item.dart';
import '../services/api_service.dart';
import '../services/favorites_service.dart';
import '../widgets/state_views.dart';
import 'detail_screen.dart';

class ReelsScreen extends StatefulWidget {
  final ApiService? api;
  const ReelsScreen({super.key, this.api});

  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> with WidgetsBindingObserver {
  late final ApiService _api = widget.api ?? ApiService();
  final PageController _pageController = PageController();
  final Map<int, VideoPlayerController> _controllers = {};

  List<TitleItem> _items = [];
  Set<int> _bookmarkedIds = {};
  bool _loading = true;
  String? _error;
  bool _isOffline = false;
  int _activeIndex = 0;
  bool _muted = false;

  String? _trailerUrl(TitleItem item) {
    final raw = item.omdb['trailer']?.toString().trim();
    if (raw == null || raw.isEmpty || raw == 'N/A') return null;
    return raw;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadBookmarks();
    _loadTeasers();
  }

  Future<void> _loadBookmarks() async {
    final ids = await FavoritesService.getBookmarkedIds();
    if (mounted) setState(() => _bookmarkedIds = ids.toSet());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _controllers[_activeIndex]?.pause();
    } else {
      _controllers[_activeIndex]?.play();
    }
  }

  @override
  void deactivate() {
    _controllers[_activeIndex]?.pause();
    super.deactivate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    for (final c in _controllers.values) {
      c.dispose();
    }
    _controllers.clear();
    if (widget.api == null) _api.close();
    super.dispose();
  }

  Future<void> _loadTeasers() async {
    setState(() {
      _loading = true;
      _error = null;
      _isOffline = false;
    });
    try {
      final results = await _api.searchCatalog(page: 1);
      final withTrailer = results.where((t) => _trailerUrl(t) != null).toList();
      if (!mounted) return;
      setState(() {
        _items = withTrailer;
        _loading = false;
      });
      if (withTrailer.isNotEmpty) {
        _initController(0);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
        _isOffline = e.isOffline;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'خطا در دریافت تیزرها';
      });
    }
  }

  Future<void> _initController(int index) async {
    if (index < 0 || index >= _items.length) return;
    if (_controllers.containsKey(index)) {
      _controllers[index]?.setVolume(_muted ? 0 : 1);
      _controllers[index]?.play();
      return;
    }
    final url = _trailerUrl(_items[index]);
    if (url == null) return;

    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    _controllers[index] = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(_muted ? 0 : 1);
      if (mounted && _activeIndex == index) {
        await controller.play();
        setState(() {});
      }
    } catch (_) {
      // Video failed to initialize; UI will show fallback poster.
    }
  }

  void _onPageChanged(int newIndex) {
    _controllers[_activeIndex]?.pause();
    setState(() => _activeIndex = newIndex);
    _initController(newIndex);
    final toRemove = _controllers.keys.where((k) => (k - newIndex).abs() > 1).toList();
    for (final k in toRemove) {
      _controllers[k]?.dispose();
      _controllers.remove(k);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return FilmcaseErrorView(message: _error!, isOffline: _isOffline, onRetry: _loadTeasers);
    }
    if (_items.isEmpty) {
      return const FilmcaseEmptyView(
        icon: Icons.ondemand_video_outlined,
        title: 'تیزری برای نمایش یافت نشد',
        subtitle: 'در حال حاضر هیچ اثر دارای تیزر معتبر در فید وجود ندارد.',
      );
    }

    return PageView.builder(
      controller: _pageController,
      scrollDirection: Axis.vertical,
      itemCount: _items.length,
      onPageChanged: _onPageChanged,
      itemBuilder: (context, index) {
        final item = _items[index];
        final controller = _controllers[index];
        final initialized = controller != null && controller.value.isInitialized;
        final displayName = item.titleFa.isNotEmpty ? item.titleFa : item.title;
        final plotText = (item.plotFa != null && item.plotFa!.isNotEmpty) ? item.plotFa : item.plot;

        return Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              onTap: () {
                if (!initialized) return;
                setState(() {
                  if (controller.value.isPlaying) {
                    controller.pause();
                  } else {
                    controller.play();
                  }
                });
              },
              child: initialized
                  ? FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: controller.value.size.width,
                        height: controller.value.size.height,
                        child: VideoPlayer(controller),
                      ),
                    )
                  : (item.poster != null
                      ? Image.network(item.poster!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink())
                      : const ColoredBox(color: Colors.black)),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black26, Colors.transparent, Colors.black87],
                  stops: [0.0, 0.45, 1.0],
                ),
              ),
            ),
            Positioned(
              left: 16,
              bottom: 24,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(_muted ? Icons.volume_off_rounded : Icons.volume_up_rounded, color: Colors.white),
                    onPressed: () {
                      setState(() => _muted = !_muted);
                      _controllers[_activeIndex]?.setVolume(_muted ? 0 : 1);
                    },
                  ),
                  const SizedBox(height: 8),
                  IconButton(
                    icon: Icon(
                      _bookmarkedIds.contains(item.id) ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                      color: Colors.white,
                    ),
                    onPressed: () async {
                      final added = await FavoritesService.toggleBookmark(item.id);
                      if (mounted) {
                        setState(() {
                          if (added) {
                            _bookmarkedIds.add(item.id);
                          } else {
                            _bookmarkedIds.remove(item.id);
                          }
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  IconButton(
                    icon: const Icon(Icons.info_outline_rounded, color: Colors.white),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => DetailScreen(titleId: item.id, initialTitle: item)),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              right: 16,
              left: 72,
              bottom: 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    displayName,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (item.year.isNotEmpty) item.year,
                      if (item.rating > 0) 'IMDb ${item.rating}',
                      item.kind == 'series' ? 'سریال' : 'فیلم',
                      if (!item.isFree) 'خریدنی' else 'رایگان',
                    ].join(' • '),
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  if (plotText != null && plotText.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      plotText,
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (initialized) ...[
                    const SizedBox(height: 10),
                    VideoProgressIndicator(
                      controller,
                      allowScrubbing: true,
                      colors: VideoProgressColors(
                        playedColor: Theme.of(context).colorScheme.primary,
                        bufferedColor: Colors.white38,
                        backgroundColor: Colors.white12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
