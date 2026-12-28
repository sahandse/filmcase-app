import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api/api_client.dart';
import '../../core/di/injection_container.dart';
import '../../core/family/family_mode.dart';
import '../../core/models/filmcase_models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/filmcase_poster.dart';
import '../../core/ui/filmcase_ui.dart';
import '../../core/ui/persian_date.dart';
import '../auth/auth_repository.dart';
import '../tv/tv_catalog.dart';
import 'watchlist_api.dart';

/// Favorites tab. Matches the FilmTime layout: large title, movie/series tabs
/// with a yellow underline, then a three-column poster grid.
class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({super.key});
  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
  List<String> _keys = [];
  final Map<String, MediaTitle> _titles = {};
  final Set<String> _failed = {};
  final Set<String> _fetching = {};
  bool _loading = true;
  bool _signedIn = false;
  int _tab = 0;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    ++_generation;
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    final prefs = await SharedPreferences.getInstance();
    final signedIn = await sl<AuthRepository>().isLoggedIn();
    final local = prefs.getStringList('filmcase_saved_titles') ?? [];
    if (!mounted || generation != _generation) return;
    setState(() {
      _signedIn = signedIn;
      _keys = List<String>.from(local);
      _loading = false;
      _titles.removeWhere((key, _) => !local.contains(key));
      _failed.removeWhere((key) => !local.contains(key));
    });
    if (signedIn) {
      try {
        final merged = await WatchlistApi().merge(local);
        if (merged != null) {
          final current = _keys.toSet();
          final next = merged.toSet();
          if (current.length != next.length || !current.containsAll(next)) {
            await prefs.setStringList('filmcase_saved_titles', merged);
            if (!mounted || generation != _generation) return;
            setState(() {
              _keys = merged;
              _titles.removeWhere((key, _) => !next.contains(key));
              _failed.removeWhere((key) => !next.contains(key));
            });
          }
        }
      } catch (_) {}
    }
    for (final key in List<String>.from(_keys)) {
      _fetch(key, generation);
    }
  }

  Future<void> _fetch(String key, int generation) async {
    if (_titles.containsKey(key) || _fetching.contains(key)) return;
    _fetching.add(key);
    MediaTitle? title;
    try {
      final result = await sl<ApiClient>().getRaw('/titles/${Uri.encodeComponent(key)}');
      if (result.isSuccessful) {
        final decoded = jsonDecode(result.rawBody);
        if (decoded is Map) {
          final data = decoded['data'] is Map ? decoded['data'] as Map : decoded;
          final item = data['title'] is Map ? data['title'] as Map : data;
          title = MediaTitle.fromJson(Map<String, dynamic>.from(item));
        }
      }
    } catch (_) {}
    _fetching.remove(key);
    if (!mounted || generation != _generation) return;
    setState(() {
      if (title != null) {
        _titles[key] = title;
        _failed.remove(key);
      } else {
        _failed.add(key);
      }
    });
  }

  Future<void> _open(MediaTitle title) async {
    if (title.slug == null || !FamilyMode.allows(title)) return;
    await context.push('/detail/${Uri.encodeComponent(title.slug!)}');
    if (mounted) await _load();
  }

  Future<void> _remove(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final keys = List<String>.from(prefs.getStringList('filmcase_saved_titles') ?? []);
    keys.remove(key);
    await prefs.setStringList('filmcase_saved_titles', keys);
    try {
      await WatchlistApi().remove(key);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _keys.remove(key);
      _titles.remove(key);
      _failed.remove(key);
    });
  }

  Future<void> _favoriteMenu(MediaTitle title) async {
    final key = title.slug ?? '';
    if (key.isEmpty || FamilyMode.enabled.value) return;
    final remove = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            title: Text(title.displayTitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
          ListTile(
            leading: const Icon(Icons.favorite_border, color: AppColors.primary),
            title: const Text('حذف از علاقه‌مندی‌ها'),
            onTap: () => Navigator.pop(ctx, true),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('جزئیات عنوان'),
            onTap: () => Navigator.pop(ctx, false),
          ),
        ]),
      ),
    );
    if (remove == true) await _remove(key);
  }

  @override
  Widget build(BuildContext context) {
    final tv = TvDevice.active;
    final movies = <MediaTitle>[];
    final series = <MediaTitle>[];
    final unknown = <String>[];
    for (final key in _keys) {
      final title = _titles[key];
      if (title == null) {
        if (_failed.contains(key)) unknown.add(key);
      } else if (title.type == 'series' || title.seasons.isNotEmpty) {
        series.add(title);
      } else {
        movies.add(title);
      }
    }
    final visible = _tab == 0 ? movies : series;
    final busy = _keys.isNotEmpty && _titles.isEmpty && _failed.isEmpty;
    final width = MediaQuery.sizeOf(context).width;
    final columns = tv ? (width < 900 ? 5 : width < 1400 ? 6 : 7) : FilmcaseLayout.posterColumns(width);
    const accent = AppColors.primary;

    Widget tabButton(String label, int count, int index) {
      final selected = _tab == index;
      return Expanded(
        child: InkWell(
          onTap: () => setState(() => _tab = index),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 13),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: selected ? accent : const Color(0xFF2E2E2E), width: 3)),
            ),
            child: Text(
              '$label (${toPersianDigits(count)})',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: selected ? accent : Colors.white70,
              ),
            ),
          ),
        ),
      );
    }

    final body = _loading || busy
        ? const FilmcaseLoading()
        : Column(children: [
            if (_signedIn)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(children: [
                  const Icon(Icons.cloud_done_outlined, size: 16, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Expanded(child: Text('این لیست با حساب شما همگام است.', style: TextStyle(fontSize: 12, color: AppColors.muted))),
                  TextButton.icon(
                    onPressed: _load,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('بروزرسانی'),
                  ),
                ]),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: Row(children: [
                tabButton('فیلم‌ها', movies.length, 0),
                const SizedBox(width: 18),
                tabButton('سریال‌ها', series.length, 1),
              ]),
            ),
            Expanded(
              child: _keys.isEmpty
                  ? const FilmcaseEmpty(
                      icon: Icons.favorite_border_rounded,
                      title: 'لیست علاقه‌مندی‌های شما خالی است',
                      detail: 'از صفحه هر عنوان، قلب را بزنید تا اینجا ذخیره شود.',
                    )
                  : visible.isEmpty && unknown.isEmpty
                      ? FilmcaseEmpty(
                          icon: Icons.favorite_border_rounded,
                          title: _tab == 0 ? 'فیلمی در علاقه‌مندی‌ها نیست' : 'سریالی در علاقه‌مندی‌ها نیست',
                          detail: 'از تب دیگر یا صفحه عنوان‌ها انتخاب کنید.',
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: CustomScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            slivers: [
                              SliverPadding(
                                padding: EdgeInsets.fromLTRB(tv ? 24 : 16, 18, tv ? 24 : 16, 8),
                                sliver: SliverGrid(
                                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columns,
                                    childAspectRatio: 0.58,
                                    crossAxisSpacing: tv ? 20 : 12,
                                    mainAxisSpacing: tv ? 24 : 18,
                                  ),
                                  delegate: SliverChildBuilderDelegate(
                                    (context, i) {
                                      final title = visible[i];
                                      final card = FilmcasePosterCard(
                                        title: title,
                                        onTap: tv ? null : () => _open(title),
                                        onLongPress: tv ? null : () => _favoriteMenu(title),
                                      );
                                      if (!tv) return card;
                                      return TvFocusTile(
                                        autofocus: i == 0 && _tab == 0,
                                        enlarge: true,
                                        onPressed: () => _open(title),
                                        onMenu: () => _favoriteMenu(title),
                                        child: card,
                                      );
                                    },
                                    childCount: visible.length,
                                  ),
                                ),
                              ),
                              if (unknown.isNotEmpty)
                                SliverToBoxAdapter(
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      const Text('عناوین در دسترس نیست', style: TextStyle(color: AppColors.muted, fontSize: 12)),
                                      const SizedBox(height: 6),
                                      for (final key in unknown)
                                        ListTile(
                                          dense: true,
                                          leading: const Icon(Icons.movie_outlined, color: AppColors.muted),
                                          title: Text(key, maxLines: 1, overflow: TextOverflow.ellipsis),
                                          trailing: IconButton(
                                            tooltip: 'حذف از علاقه‌مندی‌ها',
                                            icon: const Icon(Icons.close, color: AppColors.muted),
                                            onPressed: () => _remove(key),
                                          ),
                                        ),
                                    ]),
                                  ),
                                ),
                              const SliverToBoxAdapter(child: SizedBox(height: 24)),
                            ],
                          ),
                        ),
            ),
          ]);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 68,
        titleSpacing: 16,
        title: const Row(children: [
          Icon(Icons.favorite_rounded, color: AppColors.primary, size: 28),
          SizedBox(width: 10),
          Text('علاقه‌مندی‌ها', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        ]),
        actions: [
          IconButton(tooltip: 'بروزرسانی', icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: body,
    );
  }
}
