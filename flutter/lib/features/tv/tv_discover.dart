import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_constants.dart';
import '../../core/di/injection_container.dart';
import '../../core/family/family_mode.dart';
import '../../core/models/filmcase_models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/persian_date.dart';
import '../genres/data/datasources/genre_catalogue.dart';
import 'tv_catalog.dart';

const Map<String, String> tvCountries = {
  'United States': 'آمریکا',
  'United Kingdom': 'انگلیس',
  'South Korea': 'کره جنوبی',
  'Japan': 'ژاپن',
  'France': 'فرانسه',
  'Germany': 'آلمان',
  'India': 'هند',
  'Turkey': 'ترکیه',
  'Iran': 'ایران',
  'Spain': 'اسپانیا',
  'Italy': 'ایتالیا',
  'China': 'چین',
  'Canada': 'کانادا',
  'Australia': 'استرالیا',
  'Russia': 'روسیه',
  'Mexico': 'مکزیک',
  'Brazil': 'برزیل',
  'Argentina': 'آرژانتین',
  'Sweden': 'سوئد',
  'Denmark': 'دانمارک',
  'Norway': 'نروژ',
  'Thailand': 'تایلند',
  'Egypt': 'مصر',
  'Saudi Arabia': 'عربستان',
  'United Arab Emirates': 'امارات',
  'Poland': 'لهستان',
  'Netherlands': 'هلند',
  'Switzerland': 'سوئیس',
  'Ireland': 'ایرلند',
  'New Zealand': 'نیوزیلند',
  'Hong Kong': 'هنگ کنگ',
  'Taiwan': 'تایوان',
  'Indonesia': 'اندونزی',
  'Philippines': 'فیلیپین',
  'South Africa': 'آفریقای جنوبی',
  'Ukraine': 'اوکراین',
  'Belgium': 'بلژیک',
  'Austria': 'اتریش',
  'Greece': 'یونان',
  'Portugal': 'پرتغال',
  'Finland': 'فنلاند',
  'Iceland': 'ایسلند',
  'Colombia': 'کلمبیا',
  'Chile': 'شیلی',
  'Romania': 'رومانی',
  'Czech Republic': 'چک',
  'Hungary': 'مجارستان',
  'Israel': 'اسرائیل',
  'Singapore': 'سنگاپور',
  'Malaysia': 'مالزی',
};

/// TV discovery browser for genres, countries and actors (remote-first).
class TvDiscoverScreen extends StatefulWidget {
  const TvDiscoverScreen({super.key, required this.kind});
  /// 'genre', 'country' or 'actor'.
  final String kind;
  @override
  State<TvDiscoverScreen> createState() => _TvDiscoverScreenState();
}

class _TvDiscoverScreenState extends State<TvDiscoverScreen> {
  final firstFilterFocus = FocusNode(debugLabel: 'TV discover first filter');
  final firstResultFocus = FocusNode(debugLabel: 'TV discover first result');
  final firstKeyFocus = FocusNode(debugLabel: 'TV discover first key');
  final queryFocus = FocusNode(debugLabel: 'TV discover query');
  final scroll = ScrollController();
  List<Genre> genres = [];
  List<String> countries = const [];
  String selectedGenre = '';
  String selectedCountry = 'United States';
  String query = '';
  String submittedQuery = '';
  bool loading = false, loadingFilters = false, more = false, keyboard = false;
  bool numeric = false, latin = false, shift = false;
  String? error, next, filterError;
  List<MediaTitle> results = [];
  int generation = 0;
  bool get isActor => widget.kind == 'actor';
  bool get isCountry => widget.kind == 'country';
  bool get isGenre => widget.kind == 'genre';
  String get heading => isGenre ? 'ژانرها' : isCountry ? 'کشورها' : 'بازیگران';

  @override
  void initState() {
    super.initState();
    countries = tvCountries.keys.toList();
    if (isGenre) _loadGenres();
    if (isCountry) _load();
    if (isActor) keyboard = true;
  }

  @override
  void dispose() {
    ++generation;
    scroll.dispose();
    firstFilterFocus.dispose();
    firstResultFocus.dispose();
    firstKeyFocus.dispose();
    queryFocus.dispose();
    super.dispose();
  }

  Future<void> _loadGenres() async {
    setState(() { loadingFilters = true; filterError = null; });
    try {
      final list = await GenreCatalogue(sl<ApiClient>()).genres();
      if (!mounted) return;
      setState(() {
        genres = list;
        loadingFilters = false;
        if (selectedGenre.isEmpty && list.isNotEmpty) selectedGenre = GenreCatalogue.key(list.first);
      });
      if (list.isNotEmpty) _load();
    } catch (_) {
      if (mounted) setState(() { loadingFilters = false; filterError = 'دریافت ژانرها ناموفق بود'; });
    }
  }

  String? _nextFrom(PaginatedTitles page) {
    final direct = GenreCatalogue.nextUrl(page.nextPageUrl);
    if (direct != null) return direct;
    if (page.page != null && page.lastPage != null && page.page! < page.lastPage!) {
      final uri = Uri.parse(ApiConstants.baseApiUrl + ApiConstants.endpointTitles).replace(queryParameters: {
        'per_page': '36',
        if (isGenre) 'genre': selectedGenre,
        if (isCountry) 'country': selectedCountry,
        if (isActor) 'q': submittedQuery.trim(),
        if (isGenre || isCountry) 'sort': 'updated',
        'page': (page.page! + 1).toString(),
      });
      return uri.toString();
    }
    return null;
  }

  Future<void> _load({bool append = false}) async {
    if (isGenre && selectedGenre.isEmpty) return;
    if (isActor && submittedQuery.trim().length < 2) return;
    if (append && (loading || next == null)) return;
    final gen = ++generation;
    setState(() { loading = !append; more = append; error = null; if (!append) { results = []; next = null; } });
    try {
      final api = sl<ApiClient>();
      final response = append
          ? await api.getRaw(next!)
          : await api.getRaw(ApiConstants.endpointTitles, queryParams: {
              'per_page': '36',
              if (isGenre) 'genre': selectedGenre,
              if (isCountry) 'country': selectedCountry,
              if (isActor) 'q': submittedQuery.trim(),
              if (isGenre || isCountry) 'sort': 'updated',
            });
      if (!response.isSuccessful) throw StateError('request');
      final page = PaginatedTitles.fromJson(jsonDecode(response.rawBody));
      if (!mounted || gen != generation) return;
      final unique = <String, MediaTitle>{if (append) for (final t in results) (t.slug ?? t.displayTitle): t};
      for (final t in page.items.where(FamilyMode.allows)) {
        if (t.slug != null) unique[t.slug!] = t;
      }
      setState(() {
        results = unique.values.toList();
        next = _nextFrom(page);
        loading = false;
        more = false;
      });
      if (!append && results.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && results.isNotEmpty) firstResultFocus.requestFocus();
        });
      }
    } catch (_) {
      if (mounted && gen == generation) setState(() { loading = false; more = false; error = 'دریافت اطلاعات ناموفق بود'; });
    }
  }

  void _chooseGenre(String key) {
    if (selectedGenre == key) return;
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() => selectedGenre = key);
    _load();
  }

  void _chooseCountry(String value) {
    if (selectedCountry == value) return;
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() => selectedCountry = value);
    _load();
  }

  void _openKeyboard() {
    setState(() => keyboard = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && keyboard) firstKeyFocus.requestFocus();
    });
  }

  void _submitActor() {
    final value = query.trim();
    if (value.length < 2) return;
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() { keyboard = false; submittedQuery = value; });
    _load();
  }

  Widget _filterTile(String label, {String? count, required bool active, bool autofocus = false, FocusNode? focusNode, required VoidCallback onPressed}) {
    return TvFocusTile(
      autofocus: autofocus,
      focusNode: focusNode,
      selected: active,
      fill: const Color(0xFF262626),
      onPressed: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: active ? AppColors.primary : const Color(0xFFF4F4F6))),
          if (count != null) Padding(padding: const EdgeInsets.only(right: 6), child: Text('($count)', style: const TextStyle(fontSize: 11, color: Color(0xFFB8B8C2)))),
        ]),
      ),
    );
  }

  Widget _genreBar(bool compact) {
    if (loadingFilters) return const Padding(padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8), child: LinearProgressIndicator(minHeight: 3));
    if (filterError != null) {
      return Padding(padding: const EdgeInsets.fromLTRB(18, 4, 18, 8), child: TvFocusTile(onPressed: _loadGenres, child: Padding(padding: const EdgeInsets.all(10), child: Text('$filterError — تلاش مجدد'))));
    }
    if (genres.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: compact ? 46 : 54,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        itemCount: genres.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final g = genres[i];
          final key = GenreCatalogue.key(g);
          return _filterTile(
            g.name,
            count: g.total == null ? null : toPersianDigits(g.total!),
            active: key == selectedGenre,
            autofocus: i == 0,
            focusNode: i == 0 ? firstFilterFocus : null,
            onPressed: () => _chooseGenre(key),
          );
        },
      ),
    );
  }

  Widget _countryBar(bool compact) {
    return SizedBox(
      height: compact ? 46 : 54,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        itemCount: countries.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final value = countries[i];
          return _filterTile(
            tvCountries[value] ?? value,
            active: value == selectedCountry,
            autofocus: i == 0,
            focusNode: i == 0 ? firstFilterFocus : null,
            onPressed: () => _chooseCountry(value),
          );
        },
      ),
    );
  }

  Widget _actorBar() {
    final label = query.trim().isEmpty ? (submittedQuery.isEmpty ? 'جستجوی نام بازیگر' : submittedQuery) : query.trim();
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 2, 18, 8),
      child: Row(children: [
        TvFocusTile(
          focusNode: queryFocus,
          fill: const Color(0xFF101010),
          onPressed: _openKeyboard,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.search, size: 20),
              const SizedBox(width: 8),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
        if (submittedQuery.isNotEmpty && !keyboard) Padding(padding: const EdgeInsets.only(right: 12), child: Text('نتایج برای «$submittedQuery»', style: const TextStyle(color: Color(0xFFB8B8C2), fontSize: 12.5))),
      ]),
    );
  }

  Widget _key(String label, VoidCallback action, {int flex = 1, bool first = false}) => Expanded(
    flex: flex,
    child: Padding(
      padding: const EdgeInsets.all(3),
      child: TvFocusTile(
        autofocus: first,
        focusNode: first ? firstKeyFocus : null,
        fill: const Color(0xFF323232),
        onPressed: action,
        child: SizedBox(height: MediaQuery.sizeOf(context).height < 500 ? 28 : 36, child: Center(child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)))),
      ),
    ),
  );

  Widget _keys() {
    final letters = numeric ? ['1234567890', '@#&()-_+', '!?:/'] : latin ? ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'] : ['ابپتثجچحخد', 'ذرزژسشصضطظ', 'عغفقکگلمنوهی'];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(color: const Color(0xFF222222), borderRadius: BorderRadius.circular(20)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (int i = 0; i < letters.length; i++)
              Row(children: [
                for (int j = 0; j < letters[i].length; j++)
                  _key(
                    shift && latin ? letters[i][j].toUpperCase() : letters[i][j],
                    () {
                      if (query.length >= 60) return;
                      setState(() { query += shift && latin ? letters[i][j].toUpperCase() : letters[i][j]; shift = false; });
                    },
                    first: i == 0 && j == 0,
                  ),
                if (i == letters.length - 1)
                  _key('⌫', () => setState(() { if (query.isNotEmpty) query = query.substring(0, query.length - 1); })),
              ]),
            Row(children: [
              _key(numeric ? 'ABC' : '123', () => setState(() => numeric = !numeric)),
              _key(latin ? 'FA' : 'EN', () => setState(() { latin = !latin; numeric = false; shift = false; })),
              if (latin && !numeric) _key('Shift', () => setState(() => shift = !shift)),
              _key('SPACE', () => setState(() { if (query.length < 60) query += ' '; }), flex: 3),
              _key('جستجو', _submitActor, flex: 2),
              _key('بستن', () {
                setState(() => keyboard = false);
                if (results.isNotEmpty) firstResultFocus.requestFocus(); else queryFocus.requestFocus();
              }, flex: 2),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _resultCard(MediaTitle t, int i) {
    final year = persianYearLabel(t.year);
    final meta = [
      if (year.isNotEmpty) year,
      t.type == 'series' ? 'سریال' : 'فیلم',
      if (t.rating != null) '★ ${t.rating!.toStringAsFixed(1)}',
    ].join('  •  ');
    return TvFocusTile(
      focusNode: i == 0 ? firstResultFocus : null,
      enlarge: true,
      enlargeScale: 1.05,
      onPressed: () {
        if (t.slug == null || !FamilyMode.allows(t)) return;
        context.push('/detail/${Uri.encodeComponent(t.slug!)}');
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(fit: StackFit.expand, children: [
          CachedNetworkImage(
            imageUrl: (t.backdropUrl?.isNotEmpty == true ? t.backdropUrl : t.posterUrl) ?? '',
            memCacheWidth: 640,
            maxWidthDiskCache: 960,
            fit: BoxFit.cover,
            errorWidget: (_, __, ___) => const ColoredBox(color: Color(0xFF252525), child: Center(child: Icon(Icons.movie_outlined, color: Colors.white38))),
          ),
          const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xCC000000)], stops: [.55, 1]))),
          Positioned(
            left: 10,
            right: 10,
            bottom: 8,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(t.displayTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Color(0xFFF4F4F6))),
              if (meta.isNotEmpty) Text(meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: Color(0xFFD6D6DE))),
            ]),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final compact = box.maxHeight < 500;
    final columns = box.maxWidth < 620 ? 2 : box.maxWidth < 980 ? 3 : box.maxWidth < 1400 ? 4 : 5;
    final emptyText = isActor
        ? (submittedQuery.isEmpty ? 'نام بازیگر را با کنترل جستجو کنید' : 'عنوانی برای این بازیگر یافت نشد')
        : 'عنوانی در دسترس نیست';
    return Scaffold(
      backgroundColor: const Color(0xFF181818),
      body: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20, compact ? 8 : 16, 20, compact ? 4 : 8),
            child: Row(children: [
              Text(heading, style: TextStyle(fontSize: compact ? 19 : 24, fontWeight: FontWeight.w900, color: const Color(0xFFF4F4F6))),
              const SizedBox(width: 12),
              Expanded(child: Text(isActor ? 'جستجوی بازیگر در میان عناوین' : isGenre ? 'یک ژانر را انتخاب کنید' : 'یک کشور را انتخاب کنید', style: const TextStyle(fontSize: 12.5, color: Color(0xFFB8B8C2)), maxLines: 1, overflow: TextOverflow.ellipsis)),
            ]),
          ),
          if (isGenre) _genreBar(compact),
          if (isCountry) _countryBar(compact),
          if (isActor) _actorBar(),
          if (loading) const LinearProgressIndicator(minHeight: 3),
          if (error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: TvFocusTile(
                onPressed: () => _load(),
                child: const Padding(padding: EdgeInsets.all(10), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.cloud_off_outlined), SizedBox(width: 8), Text('دریافت اطلاعات ناموفق بود — تلاش مجدد')])),
              ),
            ),
          Expanded(
            child: isActor && keyboard
                ? Center(child: SingleChildScrollView(padding: const EdgeInsets.all(12), child: _keys()))
                : results.isEmpty && !loading
                    ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(emptyText, style: const TextStyle(color: Color(0xFFB8B8C2), fontSize: 16), textAlign: TextAlign.center)))
                    : GridView.builder(
                        controller: scroll,
                        padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, childAspectRatio: 16 / 9, crossAxisSpacing: 14, mainAxisSpacing: 14),
                        itemCount: results.length,
                        itemBuilder: (context, i) => _resultCard(results[i], i),
                      ),
          ),
          if (!(isActor && keyboard) && next != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
              child: TvFocusTile(
                enabled: !more && !loading,
                onPressed: () => _load(append: true),
                child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9), child: Text(more ? 'در حال دریافت...' : 'عناوین بیشتر')),
              ),
            ),
        ]),
      ),
    );
  });
}
