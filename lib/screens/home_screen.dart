import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/home_feed.dart';
import '../models/title_item.dart';
import '../services/api_service.dart';
import '../services/favorites_service.dart';
import '../widgets/catalog_skeleton.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/hero_carousel.dart';
import '../widgets/movie_card.dart';
import '../widgets/section_header.dart';
import 'detail_screen.dart';
import 'search_screen.dart';
import 'profile_screen.dart';
class HomeScreen extends StatefulWidget {
  final ApiService? api;
  const HomeScreen({super.key, this.api});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}
class _HomeScreenState extends State<HomeScreen> {
  late final ApiService _api = widget.api ?? ApiService();
  HomeFeed? _feed;
  bool _loading = true, _failed = false;
  int _request = 0;
  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _request++; if (widget.api == null) _api.close(); super.dispose(); }
  Future<void> _load() async {
    final request = ++_request;
    setState(() { _loading = true; _failed = false; });
    try {
      final data = await _api.getHomeLayout();
      if (mounted && request == _request) setState(() { _feed = data; _loading = false; });
    } catch (_) {
      if (mounted && request == _request) setState(() { _failed = true; _loading = false; });
    }
  }
  void _open(TitleItem item) => Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => DetailScreen(titleId: item.id, initialTitle: item)));
  void _search([Map<String, String> filters = const {}]) => Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => SearchScreen(initialFilters: filters)));
  @override
  Widget build(BuildContext context) {
    final feed = _feed;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: CustomAppBar(onSearchTap: () => _search(), onProfileTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const ProfileScreen()))),
      body: _loading ? const CatalogSkeleton() : _failed ? Center(child: FilledButton.icon(
        onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('خطا در اتصال؛ تلاش دوباره')))
      : RefreshIndicator(onRefresh: _load, child: ListView(
          padding: EdgeInsets.only(top: feed!.slides.isEmpty ? 90 : 0, bottom: 32),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if (feed.slides.isNotEmpty) HeroCarousel(
              items: feed.slides.map((s) => s.item).toList(),
              backgrounds: feed.slides.map((s) => wide ? s.web ?? s.mobile : s.mobile ?? s.web).toList(),
              onWatchTap: _open, onDetailTap: _open,
              onBookmarkTap: (item) async {
                final saved = await FavoritesService.toggleBookmark(item.id);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(saved ? 'به لیست من اضافه شد.' : 'از لیست من حذف شد.')));
              }),
            if (feed.slides.isEmpty && feed.sections.isEmpty) const Padding(padding: EdgeInsets.all(32),
              child: Column(children: [Icon(Icons.movie_outlined, size: 52), SizedBox(height: 16),
                Text('هنوز محتوایی برای نمایش منتشر نشده است.', textAlign: TextAlign.center)])),
            if (feed.sections.isNotEmpty) Padding(padding: const EdgeInsets.all(16), child: Wrap(spacing: 8, runSpacing: 8, children: [
              ActionChip(label: const Text('فیلم‌ها'), onPressed: () => _search({'kind':'movie'})),
              ActionChip(label: const Text('سریال‌ها'), onPressed: () => _search({'kind':'series'})),
            ])),
            for (final section in feed.sections) ...[
              SectionHeader(title: section.title, onMoreTap: section.curated ? null : () => _search(section.filters)),
              SizedBox(height: section.filters['kind'] == 'episode' ? 140 : 245,
                child: ListView.separated(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: section.items.length, separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, index) {
                    final item = section.items[index];
                    if (item.kind != 'episode') return MovieCard(item: item, onTap: () => _open(item));
                    return SizedBox(width: 300, child: Card(child: InkWell(onTap: () => _open(item),
                      child: Row(children: [
                        if (item.backdrop ?? item.poster case final String image) CachedNetworkImage(
                          imageUrl: image, width: 120, height: 100, fit: BoxFit.cover, memCacheWidth: 360,
                          errorWidget: (_, __, ___) => const SizedBox(width: 120, child: Icon(Icons.movie_outlined))),
                        Expanded(child: Padding(padding: const EdgeInsets.all(12), child: Text(item.displayName, maxLines: 3, overflow: TextOverflow.ellipsis))),
                      ]))));
                  })),
            ],
          ])),
    );
  }
}
