import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../history/watch_history.dart';
import '../ads/filmcase_home_ad.dart';

import '../../core/api/api_client.dart';
import '../../core/family/family_mode.dart';
import '../../core/api/api_constants.dart';
import '../../core/di/service_locator.dart';
import '../../core/models/filmcase_models.dart';
import '../../core/theme/app_theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final ApiClient _api = sl<ApiClient>();
  HomeFeed? _feed;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final resp = await _api.getRaw(ApiConstants.endpointHome);
      if (!mounted) return;
      if (!resp.isSuccessful) {
        setState(() {
          _error = resp.errorMessage;
          _loading = false;
        });
        return;
      }
      final decoded = resp.rawBody.isEmpty ? null : _safeDecode(resp.rawBody);
      setState(() {
        _feed = HomeFeed.fromJson(decoded);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  dynamic _safeDecode(String s) {
    try {
      s = s.trim();
      if (s.startsWith('{') || s.startsWith('[')) {
        return jsonDecode(s);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _load, child: const Text('تلاش مجدد')),
            ],
          ),
        ),
      );
    }
    final feed = _feed;
    final banners = (feed?.banners ?? const <MediaTitle>[]).where(FamilyMode.allows).toList();
    final sections = (feed?.sections ?? const <HomeSection>[]).map((s) => HomeSection(title: s.title, type: s.type, items: s.items.where(FamilyMode.allows).toList())).where((s) => s.items.isNotEmpty).toList();
    final ranked = <String, MediaTitle>{};
    for (final item in [...banners, ...sections.expand((s) => s.items)]) {
      if (item.slug != null && item.rating != null) ranked[item.slug!] = item;
    }
    final top = ranked.values.toList()
      ..sort((a, b) => b.rating!.compareTo(a.rating!));
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              pinned: true,
              backgroundColor: AppColors.background,
              expandedHeight: banners.isEmpty ? 56 : (MediaQuery.sizeOf(context).height * .85).clamp(580.0, 760.0).toDouble(),
              title: Row(children: [
                Image.asset('assets/images/filmcase_logo.png', width: 30, height: 30),
                const SizedBox(width: 8),
                const Text('فیلم کیس'),
              ]),
              actions: [
                IconButton(icon: Icon(FamilyMode.enabled.value ? Icons.lock : Icons.family_restroom), tooltip: 'حالت کودک', onPressed: () => context.push('/family')),
                IconButton(icon: const Icon(Icons.person_outline), tooltip: 'پروفایل', onPressed: () => context.push('/profile')),
                IconButton(icon: const Icon(Icons.refresh), tooltip: 'به‌روزرسانی', onPressed: _load),
              ],
              flexibleSpace: banners.isEmpty ? null : FlexibleSpaceBar(
                collapseMode: CollapseMode.pin,
                background: _BannerRow(items: banners),
              ),
            ),
            if (!FamilyMode.enabled.value) SliverToBoxAdapter(child: Padding(
              padding: const EdgeInsets.all(16),
              child: OutlinedButton.icon(
                onPressed: () => context.push('/imdb'),
                icon: const Icon(Icons.movie_filter_outlined, color: Color(0xFFF5C518)),
                label: const Text('مرکز سینمایی IMDb'),
              ),
            )),
            if (!FamilyMode.enabled.value) SliverToBoxAdapter(child: const _ContinueWatching()),
            if (top.length >= 3)
              SliverToBoxAdapter(child: _Section(title: '۱۰ عنوان برتر', items: top.take(10).toList(), ranked: true)),
            for (final section in sections) ...[
              SliverToBoxAdapter(child: _Section(title: section.title, items: section.items)),
              if (section == sections.first) const SliverToBoxAdapter(child: FilmcaseHomeAd()),
            ],
            if (banners.isEmpty && sections.isEmpty)
              const SliverToBoxAdapter(child: Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('داده‌ای یافت نشد')),
              )),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }
}

class _BannerRow extends StatefulWidget {
  const _BannerRow({required this.items});
  final List<MediaTitle> items;
  @override
  State<_BannerRow> createState() => _BannerRowState();
}

class _BannerRowState extends State<_BannerRow> {
  int _index = 0;
  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: items.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (context, i) {
            final t = items[i];
            final portrait = MediaQuery.sizeOf(context).width < 600;
            final image = portrait ? t.posterUrl ?? t.backdropUrl : t.backdropUrl ?? t.posterUrl;
            return Stack(
              fit: StackFit.expand,
              children: [
                CachedNetworkImage(imageUrl: image ?? '', fit: BoxFit.cover,
                  errorWidget: (_, __, ___) => const ColoredBox(color: AppColors.surface)),
                const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Color(0xAA121316), Colors.transparent, Color(0xDD121316), AppColors.background],
                  stops: [0, .35, .78, 1],
                ))),
                Positioned(bottom: 42, left: 24, right: 24, child: Column(
                  children: [
                    Text(t.displayTitle, textAlign: TextAlign.center, maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 8),
                    Text([if(t.year != null) '${t.year}', if(t.rating != null) '★ ${t.rating}', ...t.genres.take(3).map((g) => g.name)].join(' • '),
                      textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                    const SizedBox(height: 16),
                    SizedBox(width: double.infinity, child: ElevatedButton.icon(
                      onPressed: t.slug == null || t.slug!.isEmpty ? null : () => context.push('/detail/${Uri.encodeComponent(t.slug!)}'),
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('مشاهده جزئیات'),
                    )),
                  ],
                )),
              ],
            );
          },
        ),
        Positioned(bottom: 14, left: 0, right: 0, child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(items.length, (i) => AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == _index ? 20 : 6, height: 6,
            decoration: BoxDecoration(color: i == _index ? AppColors.primary : Colors.white38, borderRadius: BorderRadius.circular(4)),
          )),
        )),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.items, this.ranked = false});
  final bool ranked;
  final String title;
  final List<MediaTitle> items;
  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
          child: Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
        SizedBox(
          height: 196,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final t = items[i];
              return GestureDetector(
                onTap: () {
                  if (t.slug != null && t.slug!.isNotEmpty) {
                    context.push('/detail/${t.slug}');
                  }
                },
                child: SizedBox(
                  width: 112,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: CachedNetworkImage(
                            imageUrl: t.posterUrl ?? '',
                            fit: BoxFit.cover,
                            width: double.infinity,
                            errorWidget: (_, __, ___) => Container(color: AppColors.surface),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        ranked ? '${i + 1}. ${t.displayTitle}' : t.displayTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.onSurface),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ContinueWatching extends StatelessWidget {
  const _ContinueWatching();
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: WatchHistory.revision,
    builder: (context, _, __) {
      final entries = WatchHistory.read(sl<SharedPreferences>()).where((e) => e['completed'] != true).take(10).toList();
      if (entries.isEmpty) return const SizedBox.shrink();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [
          const Expanded(child: Text('ادامه تماشا', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
          TextButton(onPressed: () => context.push('/history'), child: const Text('همه')),
        ])),
        SizedBox(height: 154, child: ListView.separated(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: entries.length, separatorBuilder: (_, __) => const SizedBox(width: 10), itemBuilder: (context, i) {
          final e = entries[i];
          return InkWell(onTap: () { final slug = e['slug']?.toString() ?? ''; if (slug.isNotEmpty) context.push('/detail/${Uri.encodeComponent(slug)}'); },
            child: SizedBox(width: 164, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Stack(fit: StackFit.expand, children: [
                ClipRRect(borderRadius: BorderRadius.circular(10), child: CachedNetworkImage(imageUrl: e['poster']?.toString() ?? '', fit: BoxFit.cover, errorWidget: (_, __, ___) => const ColoredBox(color: AppColors.surface))),
                const Center(child: Icon(Icons.play_circle_fill, color: Colors.white, size: 36)),
              ])),
              LinearProgressIndicator(value: WatchHistory.progress(e)),
              const SizedBox(height: 6),
              Text(e['title']?.toString() ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
              Text('${(WatchHistory.progress(e)*100).round()}٪ تماشا شده', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
            ])));
        })),
      ]);
    },
  );
}
