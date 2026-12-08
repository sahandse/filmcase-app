import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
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
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  dynamic _safeDecode(String s) {
    try {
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('FilmCase'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, size: 22),
            tooltip: 'جستجو',
            onPressed: () => context.push('/search'),
          ),
          IconButton(
            icon: const Icon(Icons.person_outline, size: 22),
            tooltip: 'پروفایل',
            onPressed: () => context.push('/profile'),
          ),
        ],
      ),
      body: feed == null || (feed.banners.isEmpty && feed.sections.isEmpty)
          ? RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                children: const [
                  SizedBox(height: 180),
                  Center(child: Text('داده‌ای یافت نشد', style: TextStyle(color: AppColors.muted))),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  if (feed.banners.isNotEmpty) _BannerRow(items: feed.banners),
                  for (final s in feed.sections) _Section(title: s.title, items: s.items),
                ],
              ),
            ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border, width: 0.7)),
        ),
        child: NavigationBar(
          selectedIndex: 0,
          onDestinationSelected: (idx) {
            switch (idx) {
              case 1:
                context.push('/movies');
                break;
              case 2:
                context.push('/series');
                break;
              case 3:
                context.push('/downloads');
                break;
            }
          },
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'خانه'),
            NavigationDestination(icon: Icon(Icons.movie_outlined), label: 'فیلم‌ها'),
            NavigationDestination(icon: Icon(Icons.tv_outlined), label: 'سریال‌ها'),
            NavigationDestination(icon: Icon(Icons.download_outlined), label: 'دانلودها'),
          ],
        ),
      ),
    );
  }
}

class _BannerRow extends StatelessWidget {
  const _BannerRow({required this.items});
  final List<MediaTitle> items;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 204,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final t = items[i];
          final cardWidth = MediaQuery.of(context).size.width - 32;
          return GestureDetector(
            onTap: () {
              if (t.slug != null && t.slug!.isNotEmpty) {
                context.push('/detail/${t.slug}');
              }
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CachedNetworkImage(
                    imageUrl: t.backdropUrl ?? t.posterUrl ?? '',
                    width: cardWidth,
                    height: 188,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => Container(width: cardWidth, color: AppColors.surface),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.78),
                          ],
                          stops: const [0.45, 1.0],
                        ),
                      ),
                    ),
                  ),
                  if (t.displayTitle.isNotEmpty)
                    SizedBox(
                      width: cardWidth,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.displayTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (t.year != null || t.rating != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  [
                                    if (t.year != null) '${t.year}',
                                    if (t.rating != null) '★ ${t.rating}',
                                  ].join(' • '),
                                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.items});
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
                        t.displayTitle,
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
