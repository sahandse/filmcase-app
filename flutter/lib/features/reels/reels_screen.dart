import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_client.dart';
import '../../core/di/injection_container.dart';
import '../../core/family/family_mode.dart';
import '../../core/models/filmcase_models.dart';
import '../../core/theme/app_theme.dart';
import '../tv/tv_catalog.dart';
import '../watchlist/data/datasources/watchlist_remote_datasource.dart';

/// Instagram-style reels: every published title that has a trailer appears here
/// in random order. Users can like (watchlist), share and open the title.
class ReelsScreen extends StatefulWidget {
  const ReelsScreen({super.key});

  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  final _pages = PageController();
  List<MediaTitle> _reels = const [];
  bool _loading = true;
  bool _failed = false;
  int _index = 0;
  Set<String> _liked = {};

  @override
  void initState() {
    super.initState();
    _loadLikes();
    _load();
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _loadLikes() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('filmcase_saved_titles') ?? const [];
    if (mounted) setState(() => _liked = saved.toSet());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final resp = await sl<ApiClient>().getRaw('/reels', queryParams: {'limit': '15'});
      if (!resp.isSuccessful) throw StateError('reels');
      final decoded = jsonDecode(resp.rawBody);
      final raw = decoded is Map && decoded['data'] is List ? decoded['data'] as List : const [];
      final items = raw
          .whereType<Map>()
          .map((e) => MediaTitle.fromJson(Map<String, dynamic>.from(e)))
          .where((t) => t.slug != null && t.slug!.isNotEmpty && FamilyMode.allows(t) && (t.trailerUrl ?? '').trim().isNotEmpty)
          .toList();
      items.shuffle();
      if (!mounted) return;
      setState(() {
        _reels = items;
        _index = 0;
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
          _loading = false;
        });
      }
    }
  }

  Future<void> _toggleLike(MediaTitle title) async {
    final key = title.slug ?? '';
    if (key.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final saved = List<String>.from(prefs.getStringList('filmcase_saved_titles') ?? const []);
    final api = sl<WatchlistRemoteDataSource>();
    if (saved.contains(key)) {
      saved.remove(key);
      await prefs.setStringList('filmcase_saved_titles', saved);
      await api.remove(key);
    } else {
      saved.add(key);
      await prefs.setStringList('filmcase_saved_titles', saved);
      await api.add(key);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('به لیست تماشا اضافه شد'), duration: Duration(seconds: 1)));
      }
    }
    if (mounted) setState(() => _liked = saved.toSet());
  }

  Future<void> _share(MediaTitle title) async {
    final text = [title.displayTitle, if (title.overview?.trim().isNotEmpty == true) title.overview!.trim(), 'تماشا در فیلم کیس: https://new.filmcase.ir/title/${title.slug}'].join('\n');
    try {
      await const MethodChannel('filmcase/share').invokeMethod<void>('shareText', {'text': text});
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اشتراک‌گذاری در این دستگاه در دسترس نیست')));
    }
  }

  bool _directVideo(String url) {
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    return path.endsWith('.mp4') || path.endsWith('.m3u8') || path.endsWith('.webm') || path.endsWith('.mov');
  }

  Future<void> _playTrailer(MediaTitle title) async {
    final url = (title.trailerUrl ?? '').trim();
    if (url.isEmpty) return;
    if (_directVideo(url)) {
      final query = Uri(queryParameters: {
        'url': url,
        'title': title.displayTitle,
        'slug': title.slug ?? '',
        'mediaKey': 'trailer:${title.slug}',
        if (title.posterUrl != null) 'poster': title.posterUrl!,
      }).query;
      context.push('/player?$query');
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri != null) {
      try {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _failed
              ? _message(Icons.wifi_off, 'دریافت تیزرها ناموفق بود', 'تلاش مجدد', _load)
              : _reels.isEmpty
                  ? _message(Icons.movie_filter_outlined, 'هنوز تیزری اضافه نشده', 'بازخوانی', _load)
                  : Stack(children: [
                      PageView.builder(
                        controller: _pages,
                        scrollDirection: Axis.vertical,
                        itemCount: _reels.length,
                        onPageChanged: (i) => setState(() => _index = i),
                        itemBuilder: (context, i) => _reel(_reels[i]),
                      ),
                      Positioned(
                        top: MediaQuery.paddingOf(context).top + 10,
                        left: 16,
                        right: 16,
                        child: Row(children: [
                          const Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.slow_motion_video_rounded, color: AppColors.primary),
                            SizedBox(width: 6),
                            Text('ریلز فیلم کیس', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: Colors.white)),
                          ]),
                          const Spacer(),
                          IconButton.filled(
                            style: IconButton.styleFrom(backgroundColor: Colors.black45, foregroundColor: Colors.white),
                            tooltip: 'تیزر تصادفی جدید',
                            onPressed: _load,
                            icon: const Icon(Icons.shuffle_rounded),
                          ),
                        ]),
                      ),
                    ]),
    );
  }

  Widget _message(IconData icon, String text, String actionLabel, VoidCallback action) => Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 64, color: Colors.white38),
          const SizedBox(height: 12),
          Text(text, style: const TextStyle(color: Colors.white70, fontSize: 15)),
          const SizedBox(height: 14),
          OutlinedButton.icon(onPressed: action, icon: const Icon(Icons.refresh), label: Text(actionLabel)),
        ]),
      );

  Widget _reel(MediaTitle title) {
    final key = title.slug ?? '';
    final liked = _liked.contains(key);
    // Mobile app shows the main cover (poster) for trailers; the TV app keeps
    // the current backdrop image.
    final image = TvDevice.active
        ? (title.backdropUrl?.isNotEmpty == true ? title.backdropUrl! : (title.posterUrl ?? ''))
        : (title.posterUrl?.isNotEmpty == true ? title.posterUrl! : (title.backdropUrl ?? ''));
    final year = title.year?.toString() ?? '';
    final meta = [
      if (title.rating != null) '★ ${title.rating!.toStringAsFixed(1)}',
      if (year.isNotEmpty) year,
      title.type == 'series' ? 'سریال' : 'فیلم',
      ...title.genres.take(2).map((g) => g.name),
    ].join(' • ');
    return Stack(fit: StackFit.expand, children: [
      CachedNetworkImage(
        imageUrl: image,
        fit: BoxFit.cover,
        memCacheWidth: 1080,
        placeholder: (_, __) => const ColoredBox(color: Color(0xFF141414)),
        errorWidget: (_, __, ___) => const ColoredBox(color: Color(0xFF141414), child: Icon(Icons.movie_outlined, color: Colors.white24, size: 64)),
      ),
      const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x99000000), Colors.transparent, Color(0xE6000000)], stops: [0, .45, 1]))),
      Center(
        child: IconButton(
          iconSize: 76,
          tooltip: 'پخش تیزر',
          style: IconButton.styleFrom(backgroundColor: Colors.black45, foregroundColor: Colors.white),
          onPressed: () => _playTrailer(title),
          icon: const Icon(Icons.play_circle_fill_rounded),
        ),
      ),
      Align(
        alignment: Alignment.bottomCenter,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 12, 18),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  if (meta.isNotEmpty) Text(meta, style: const TextStyle(color: AppColors.primary, fontSize: 12.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(title.displayTitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, height: 1.3)),
                  if (title.overview?.trim().isNotEmpty == true) ...[
                    const SizedBox(height: 6),
                    Text(title.overview!.trim(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.7)),
                  ],
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: AppColors.onPrimary),
                    onPressed: () => context.push('/detail/' + Uri.encodeComponent(key)),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('مشاهده عنوان'),
                  ),
                ]),
              ),
              const SizedBox(width: 10),
              Column(mainAxisSize: MainAxisSize.min, children: [
                _action(Icons.favorite_rounded, liked ? 'پسندیدید' : 'پسندیدن', () => _toggleLike(title), active: liked),
                const SizedBox(height: 14),
                _action(Icons.share_rounded, 'اشتراک', () => _share(title)),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('${_index + 1}/${_reels.length}', style: const TextStyle(color: Colors.white60, fontSize: 11)),
                ),
              ]),
            ]),
          ),
        ),
      ),
    ]);
  }

  Widget _action(IconData icon, String label, VoidCallback onPressed, {bool active = false}) => Column(mainAxisSize: MainAxisSize.min, children: [
        IconButton.filled(
          style: IconButton.styleFrom(backgroundColor: Colors.black54, foregroundColor: active ? AppColors.primary : Colors.white),
          tooltip: label,
          onPressed: onPressed,
          icon: Icon(icon),
        ),
        Text(label, style: TextStyle(fontSize: 10.5, color: active ? AppColors.primary : Colors.white70)),
      ]);
}
