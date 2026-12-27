import 'dart:async';
import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_constants.dart';
import '../../core/api/api_client.dart';
import '../../core/di/service_locator.dart';
import '../../core/family/family_mode.dart';
import '../../core/models/filmcase_models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/cinema_skeleton.dart';
import '../../core/ui/filmcase_poster.dart';
import '../../core/ui/filmcase_ui.dart';
import '../../core/ui/persian_date.dart';
import '../ads/filmcase_home_ad.dart';
import '../genres/genre_archive_screen.dart';
import '../genres/genre_catalogue.dart';
import '../history/watch_history.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final ApiClient _api = sl<ApiClient>();
  HomeFeed? _feed;
  List<Genre> _siteGenres = [];
  bool _genreError = false;
  int _genreGeneration = 0;

  Future<void> _loadSiteGenres() async {
    final gen = ++_genreGeneration;
    try {
      final genres = await GenreCatalogue(_api).genres();
      if (mounted && gen == _genreGeneration) {
        setState(() {
          _siteGenres = genres;
          _genreError = false;
        });
      }
    } catch (_) {
      if (mounted && gen == _genreGeneration) setState(() => _genreError = true);
    }
  }

  String? _error;
  bool _loading = true;
  String _variant = '';
  int _year = 0;

  bool _matches(MediaTitle t) {
    if (!FamilyMode.allows(t)) return false;
    if (_year > 0 && t.year != _year) return false;
    if (_variant.isEmpty) return true;
    return t.hasVariant(_variant);
  }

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
    _loadSiteGenres();
    try {
      final resp = await _api.getRaw(ApiConstants.endpointHome, queryParams: const {'platform': 'app'});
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
      if (s.startsWith('{') || s.startsWith('[')) return jsonDecode(s);
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: CinemaSkeleton());
    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('دریافت اطلاعات ناموفق بود', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _load, child: const Text('تلاش مجدد')),
          ]),
        ),
      );
    }
    final feed = _feed;
    final available = [
      ...(feed?.banners ?? const <MediaTitle>[]),
      ...((feed?.sections ?? const <HomeSection>[]).expand((s) => s.items)),
    ].where(FamilyMode.allows).toList();
    final genreSections = _siteGenres;
    final years = available.map((t) => t.year).whereType<int>().toSet().toList()..sort((a, b) => b.compareTo(a));
    final updated = recentlyUpdatedTitles(available.where(_matches));
    final banners = (feed?.banners ?? const <MediaTitle>[])
        .where(FamilyMode.allows)
        .where((t) => t.slug != null && t.posterUrl?.isNotEmpty == true)
        .toList();
    final sections = (feed?.sections ?? const <HomeSection>[])
        .map((s) => HomeSection(
              title: s.title,
              type: s.type,
              items: catalogueUpdatedFirst(s.items.where(_matches)),
            ))
        .where((s) => s.items.isNotEmpty)
        .toList();
    final ranked = <String, MediaTitle>{};
    for (final item in [...banners, ...sections.expand((s) => s.items)]) {
      if (item.slug != null && item.rating != null) ranked[item.slug!] = item;
    }
    final top = ranked.values.toList()..sort((a, b) => b.rating!.compareTo(a.rating!));
    final heroBanners = (feed?.heroBanners ?? const <HomeHeroBanner>[])
        .where((b) => (b.imageUrl ?? '').trim().isNotEmpty)
        .toList();
    final hasSlider = heroBanners.isNotEmpty || banners.isNotEmpty;
    final screenSize = MediaQuery.sizeOf(context);
    final isWide = screenSize.width >= 720;
    final heroHeight = isWide
        ? (screenSize.height * .88).clamp(520.0, 920.0).toDouble()
        : (screenSize.height * .82).clamp(540.0, 820.0).toDouble();
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              pinned: true,
              backgroundColor: AppColors.background,
              expandedHeight: !hasSlider ? 56 : heroHeight,
              title: Row(children: [
                Image.asset('assets/images/filmcase_logo.png', width: 30, height: 30, fit: BoxFit.contain),
                const SizedBox(width: 8),
                const Text('فیلم کیس', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 21)),
              ]),
              actions: [
                IconButton(icon: Icon(FamilyMode.enabled.value ? Icons.lock : Icons.family_restroom), tooltip: 'حالت کودک', onPressed: () => context.push('/family')),
                IconButton(icon: const Icon(Icons.person_outline), tooltip: 'پروفایل', onPressed: () => context.push('/profile')),
                IconButton(icon: const Icon(Icons.refresh), tooltip: 'به‌روزرسانی', onPressed: _load),
              ],
              flexibleSpace: !hasSlider
                  ? null
                  : FlexibleSpaceBar(
                      collapseMode: CollapseMode.pin,
                      background: heroBanners.isNotEmpty
                          ? _HeroBannerRow(items: heroBanners)
                          : _BannerRow(items: banners),
                    ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 56,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  children: [
                    for (final entry in const {'': 'همه آثار', 'dub': 'دوبله فارسی', 'sub': 'زیرنویس فارسی'}.entries)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          label: Text(entry.value),
                          selected: _variant == entry.key,
                          onSelected: (_) => setState(() => _variant = entry.key),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (years.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(children: [
                    const Icon(Icons.calendar_today_outlined, size: 17, color: AppColors.primary),
                    const SizedBox(width: 8),
                    const Text('سال انتشار', style: TextStyle(fontWeight: FontWeight.w600)),
                    const Spacer(),
                    DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: years.contains(_year) ? _year : 0,
                        dropdownColor: AppColors.surface,
                        items: [
                          const DropdownMenuItem(value: 0, child: Text('همه سال‌ها')),
                          for (final y in years) DropdownMenuItem(value: y, child: Text(toPersianDigits(y))),
                        ],
                        onChanged: (v) => setState(() => _year = v ?? 0),
                      ),
                    ),
                    if (_year > 0 || _variant.isNotEmpty)
                      IconButton(
                        tooltip: 'پاک کردن فیلترها',
                        onPressed: () => setState(() {
                          _year = 0;
                          _variant = '';
                        }),
                        icon: const Icon(Icons.clear),
                      ),
                  ]),
                ),
              ),
            if (_siteGenres.isNotEmpty)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 44,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                    scrollDirection: Axis.horizontal,
                    itemCount: _siteGenres.take(10).length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final g = _siteGenres[i];
                      return ActionChip(
                        label: Text(g.name),
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => GenreArchiveScreen(genre: g, year: _year, variant: _variant),
                        )),
                      );
                    },
                  ),
                ),
              ),
            if (FamilyMode.enabled.value)
              const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.fromLTRB(16, 8, 16, 4), child: _KidsGreeting())),
            if (!FamilyMode.enabled.value) const SliverToBoxAdapter(child: _ContinueWatching()),
            if (updated.isNotEmpty)
              SliverToBoxAdapter(
                child: _Section(title: 'آخرین بروزرسانی‌ها', items: updated, onMore: () => context.go('/movies')),
              ),
            for (final section in sections) ...[
              SliverToBoxAdapter(
                child: _Section(
                  title: section.title,
                  items: section.items,
                  onMore: () => context.go(section.type == 'series' ? '/series' : '/movies'),
                ),
              ),
              if (section == sections.first) const SliverToBoxAdapter(child: FilmcaseHomeAd()),
            ],
            for (final genre in genreSections)
              SliverToBoxAdapter(
                child: _SiteGenreRail(
                  key: ValueKey('${GenreCatalogue.key(genre)}:$_genreGeneration'),
                  genre: genre,
                  year: _year,
                  variant: _variant,
                ),
              ),
            if (_genreError)
              SliverToBoxAdapter(
                child: Center(
                  child: TextButton.icon(
                    onPressed: _loadSiteGenres,
                    icon: const Icon(Icons.refresh),
                    label: const Text('دریافت دوباره ژانرهای سایت'),
                  ),
                ),
              ),
            for (final type in const ['movie','series'])
              if (top.any((t)=>t.type==type))
                SliverToBoxAdapter(child:_Section(
                  title:type=='movie'?'فیلم‌های با امتیاز بالا در صفحه اصلی':'سریال‌های با امتیاز بالا در صفحه اصلی',
                  items:top.where((t)=>t.type==type).take(10).toList(),
                  onMore:()=>context.go(type=='movie'?'/movies':'/series'),
                )),
            if (!FamilyMode.enabled.value) SliverToBoxAdapter(child: _CinemaHub()),
            if (sections.isEmpty && genreSections.isEmpty && updated.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: FilmcaseEmpty(icon: Icons.movie_outlined, title: 'عنوانی در دسترس نیست'),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }
}

class _SiteGenreRail extends StatefulWidget {
  const _SiteGenreRail({super.key, required this.genre, required this.year, required this.variant});
  final Genre genre;
  final int year;
  final String variant;
  @override
  State<_SiteGenreRail> createState() => _SiteGenreRailState();
}

class _SiteGenreRailState extends State<_SiteGenreRail> {
  List<MediaTitle> items = [];
  int? total;
  bool loading = true, failed = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final page = await GenreCatalogue(sl<ApiClient>()).page(widget.genre);
      final unique = <String, MediaTitle>{};
      for (final t in page.items) {
        final id = t.slug ?? t.id?.toString();
        if (id != null && GenreCatalogue.matches(t, widget.genre)) unique[id] = t;
      }
      if (mounted) {
        setState(() {
          items = catalogueUpdatedFirst(unique.values);
          total=page.total??widget.genre.total;
          loading = false;
          failed = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = items
        .where((t) => FamilyMode.allows(t) && (widget.year == 0 || t.year == widget.year) && (widget.variant.isEmpty || t.hasVariant(widget.variant)))
        .toList();
    void open() => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => GenreArchiveScreen(genre: widget.genre, year: widget.year, variant: widget.variant),
        ));
    if (loading) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 18, 16, 4), child: Text(widget.genre.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
        const LinearProgressIndicator(),
      ]);
    }
    if (failed) {
      return Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Align(alignment: Alignment.centerRight, child: TextButton(onPressed: load, child: const Text('تلاش مجدد'))));
    }
    final count=!FamilyMode.enabled.value&&widget.year==0&&widget.variant.isEmpty?total:null;
    final label=count==null?widget.genre.name:'${widget.genre.name} ($count)';
    if (visible.isEmpty) return TextButton(onPressed:open,child:Text('مشاهده آرشیو $label'));
    return _Section(title: label, items: visible, onMore: open);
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
  final _pages = PageController();
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 7), (_) {
      if (!mounted || widget.items.length < 2 || !_pages.hasClients || MediaQuery.disableAnimationsOf(context) || ModalRoute.of(context)?.isCurrent != true) return;
      _pages.animateToPage((_index + 1) % widget.items.length, duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _pages,
          itemCount: items.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (context, i) {
            final t = items[i];
            final image = t.posterUrl?.isNotEmpty == true ? t.posterUrl : t.backdropUrl;
            final canOpen = t.slug != null && t.slug!.isNotEmpty && FamilyMode.allows(t);
            final year = persianYearLabel(t.year);
            return Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: AppColors.background,
                  child: Stack(fit: StackFit.expand, children: [
                    CachedNetworkImage(
                      imageUrl: image ?? '',
                      memCacheWidth: 640,
                      maxWidthDiskCache: 720,
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      color: Colors.black54,
                      colorBlendMode: BlendMode.darken,
                      placeholder: (_, __) => const ColoredBox(color: AppColors.surface),
                      errorWidget: (_, __, ___) => const ColoredBox(color: AppColors.surface),
                    ),
                    CachedNetworkImage(
                      imageUrl: image ?? '',
                      memCacheWidth: 1600,
                      maxWidthDiskCache: 1920,
                      fit: BoxFit.contain,
                      alignment: Alignment.center,
                      placeholder: (_, __) => const ColoredBox(color: AppColors.surface),
                      errorWidget: (_, __, ___) => const ColoredBox(color: AppColors.surface),
                    ),
                  ]),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xDD000000), Color(0x33000000), Color(0xCC181818), AppColors.background],
                      stops: [0, .24, .72, 1],
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 40,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.primary, width: 1.2),
                            borderRadius: BorderRadius.circular(7),
                            color: const Color(0x66000000),
                          ),
                          child: Text(
                            t.type == 'series' ? 'سریال ویژه' : 'فیلم ویژه',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primary),
                          ),
                        ),
                        if (t.hasVariant('dub')) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xCC111111),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: const Text(
                              'دوبله',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFFFFE45C)),
                            ),
                          ),
                        ],
                        if (t.hasVariant('sub')) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xCC111111),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: const Text(
                              'زیرنویس',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFFD6ECFF)),
                            ),
                          ),
                        ],
                        const SizedBox(width: 8),
                        if (t.rating != null)
                          Text('★ ${t.rating!.toStringAsFixed(1)}', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 13)),
                      ]),
                      const SizedBox(height: 10),
                      Text(
                        t.displayTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 30, height: 1.2, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        [
                          if (year.isNotEmpty) year,
                          if (t.type == 'series') 'سریال' else 'فیلم',
                          ...t.genres.take(2).map((g) => g.name),
                        ].join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                      ),
                      if (t.overview?.trim().isNotEmpty == true) ...[
                        const SizedBox(height: 6),
                        Text(
                          t.overview!.trim(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xFFDDDDDD), fontSize: 12.5, height: 1.65),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: canOpen
                                ? () => context.push(Uri(path: '/detail/${Uri.encodeComponent(t.slug!)}', queryParameters: {'play': '1'}).toString())
                                : null,
                            icon: const Icon(Icons.play_arrow_rounded, size: 22),
                            label: const Text('مشاهده و دانلود', maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: const Color(0xAA161616),
                              side: const BorderSide(color: Colors.white24),
                              foregroundColor: Colors.white,
                            ),
                            onPressed: canOpen ? () => context.push('/detail/${Uri.encodeComponent(t.slug!)}') : null,
                            icon: const Icon(Icons.info_outline, size: 19),
                            label: const Text('جزئیات بیشتر', maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                      ]),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        if (items.length > 1 && MediaQuery.sizeOf(context).width >= 720) ...[
          Positioned(
            right: 12,
            top: 0,
            bottom: 0,
            child: Center(
              child: IconButton(
                style: IconButton.styleFrom(backgroundColor: const Color(0x66000000)),
                icon: const Icon(Icons.chevron_left_rounded, color: Colors.white, size: 30),
                tooltip: 'قبلی',
                onPressed: () {
                  final prev = (_index - 1 + items.length) % items.length;
                  _pages.animateToPage(prev, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                },
              ),
            ),
          ),
          Positioned(
            left: 12,
            top: 0,
            bottom: 0,
            child: Center(
              child: IconButton(
                style: IconButton.styleFrom(backgroundColor: const Color(0x66000000)),
                icon: const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 30),
                tooltip: 'بعدی',
                onPressed: () {
                  final next = (_index + 1) % items.length;
                  _pages.animateToPage(next, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                },
              ),
            ),
          ),
        ],
        Positioned(
          bottom: 14,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              items.length,
              (i) => AnimatedContainer(
                duration: FilmcaseLayout.motion(context, milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _index ? 22 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == _index ? AppColors.primary : Colors.white38,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroBannerRow extends StatefulWidget {
  const _HeroBannerRow({required this.items});
  final List<HomeHeroBanner> items;
  @override
  State<_HeroBannerRow> createState() => _HeroBannerRowState();
}

class _HeroBannerRowState extends State<_HeroBannerRow> {
  int _index = 0;
  final _pages = PageController();
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 7), (_) {
      if (!mounted || widget.items.length < 2 || !_pages.hasClients || MediaQuery.disableAnimationsOf(context) || ModalRoute.of(context)?.isCurrent != true) return;
      _pages.animateToPage((_index + 1) % widget.items.length, duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  Future<void> _open(HomeHeroBanner banner) async {
    final value = (banner.linkValue ?? '').trim();
    if (banner.linkType == 'title' && value.isNotEmpty) {
      context.push('/detail/${Uri.encodeComponent(value)}');
      return;
    }
    if (banner.linkType == 'genre') {
      context.push('/genres');
      return;
    }
    if (banner.linkType == 'actor') {
      context.push('/actors');
      return;
    }
    final uri = Uri.tryParse((banner.linkUrl ?? '').trim());
    if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
      try {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _pages,
          itemCount: items.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (context, i) {
            final banner = items[i];
            return Stack(fit: StackFit.expand, children: [
              ColoredBox(
                color: AppColors.background,
                child: Stack(fit: StackFit.expand, children: [
                  CachedNetworkImage(
                    imageUrl: banner.imageUrl ?? '',
                    memCacheWidth: 640,
                    maxWidthDiskCache: 720,
                    fit: BoxFit.cover,
                    color: Colors.black54,
                    colorBlendMode: BlendMode.darken,
                    errorWidget: (_, __, ___) => const ColoredBox(color: AppColors.surface),
                  ),
                  CachedNetworkImage(
                    imageUrl: banner.imageUrl ?? '',
                    memCacheWidth: 1600,
                    maxWidthDiskCache: 1920,
                    fit: BoxFit.contain,
                    alignment: Alignment.center,
                    errorWidget: (_, __, ___) => const ColoredBox(color: AppColors.surface),
                  ),
                ]),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xDD000000), Color(0x22000000), Color(0xCC181818), AppColors.background],
                    stops: [0, .24, .72, 1],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 40,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if ((banner.title ?? '').trim().isNotEmpty)
                      Text(
                        banner.title!.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 28, height: 1.2, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      onPressed: () => _open(banner),
                      icon: const Icon(Icons.play_arrow_rounded, size: 22),
                      label: const Text('مشاهده'),
                    ),
                  ],
                ),
              ),
            ]);
          },
        ),
        Positioned(
          bottom: 14,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              items.length,
              (i) => AnimatedContainer(
                duration: FilmcaseLayout.motion(context, milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _index ? 22 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == _index ? AppColors.primary : Colors.white38,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.items, this.onMore});
  final String title;
  final List<MediaTitle> items;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
          child: Row(children: [
            Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
            if (onMore != null)
              OutlinedButton(
                onPressed: onMore,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  side: const BorderSide(color: Color(0xFF5A5220)),
                  foregroundColor: AppColors.primary,
                  textStyle: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5, fontWeight: FontWeight.w700),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.add, size: 15),
                  SizedBox(width: 3),
                  Text('موارد بیشتر'),
                ]),
              ),
          ]),
        ),
        SizedBox(
          height: 250,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) => SizedBox(
              width: 138,
              child: FilmcasePosterCard(
                title: items[i],
                onTap: () {
                  final slug = items[i].slug;
                  if (slug != null && slug.isNotEmpty) context.push('/detail/${Uri.encodeComponent(slug)}');
                },
              ),
            ),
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
            Padding(padding: const EdgeInsets.fromLTRB(16, 18, 16, 8), child: Row(children: [
              const Expanded(child: Text('ادامه تماشا', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18))),
              TextButton(onPressed: () => context.push('/history'), child: const Text('همه')),
            ])),
            SizedBox(
              height: 186,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: entries.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, i) {
                  final e = entries[i];
                  final remaining = ((((e['duration'] as num?) ?? 0) - ((e['position'] as num?) ?? 0)) / 60000).ceil().clamp(0, 9999);
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      final slug = e['slug']?.toString() ?? '';
                      if (slug.isNotEmpty && !FamilyMode.enabled.value) {
                        context.push('/detail/${Uri.encodeComponent(slug)}?resume=${Uri.encodeQueryComponent(e['key'].toString())}');
                      }
                    },
                    child: SizedBox(
                      width: 208,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(
                          child: Stack(fit: StackFit.expand, children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: CachedNetworkImage(
                                imageUrl: e['poster']?.toString() ?? '',
                                memCacheWidth: 420,
                                maxWidthDiskCache: 720,
                                fit: BoxFit.cover,
                                errorWidget: (_, __, ___) => const ColoredBox(color: AppColors.surface),
                              ),
                            ),
                            const Center(child: Icon(Icons.play_circle_fill, color: AppColors.primary, size: 48)),
                            Positioned(
                              top: 4,
                              left: 4,
                              child: IconButton(
                                tooltip: 'حذف از ادامه تماشا',
                                onPressed: () => WatchHistory.remove(sl<SharedPreferences>(), e['key'].toString()),
                                icon: const Icon(Icons.cancel, color: Colors.white),
                              ),
                            ),
                          ]),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: WatchHistory.progress(e),
                            minHeight: 4,
                            backgroundColor: const Color(0xFF333333),
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(e['title']?.toString() ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                        Text('${toPersianDigits(remaining)} دقیقه مانده', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                      ]),
                    ),
                  );
                },
              ),
            ),
          ]);
        },
      );
}

class _CinemaHub extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('دنیای سینما', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          Row(children: [
            for (int i = 0; i < 3; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => context.push('/imdb?tab=$i'),
                    child: Container(
                      height: 104,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: AppColors.surface,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(const [Icons.emoji_events_outlined, Icons.calendar_month_outlined, Icons.newspaper_rounded][i], color: AppColors.primary, size: 27),
                        const SizedBox(height: 8),
                        Text(
                          const ['باکس آفیس', 'تاریخ اکران', 'اخبار سینما'][i],
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
          ]),
        ]),
      );
}


class _KidsGreeting extends StatelessWidget {
  const _KidsGreeting();
  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          const Icon(Icons.child_care_rounded, size: 40, color: AppColors.primary),
          const SizedBox(width: 12),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('سلام کوچولو!', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            SizedBox(height: 4),
            Text('اینجا فقط فیلم‌ها و سریال‌های مناسب کودکان نمایش داده می‌شود.', style: TextStyle(color: AppColors.muted, height: 1.5)),
          ])),
        ]),
      ),
    );
  }
}
