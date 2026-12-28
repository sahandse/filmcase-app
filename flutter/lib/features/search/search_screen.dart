import '../../core/search/catalogue_search.dart';
import '../../core/ui/filmcase_poster.dart';
import '../../core/ui/filmcase_ui.dart';
import '../../core/ui/persian_date.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api/api_client.dart';
import '../../core/family/family_mode.dart';
import '../../core/api/api_constants.dart';
import '../../core/di/injection_container.dart';
import '../../core/models/filmcase_models.dart';
import '../../core/theme/app_theme.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.initialQuery});
  final String? initialQuery;
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final ApiClient _api = sl<ApiClient>();
  final _controller = TextEditingController();
  final _visitedPages=<String>{};
  Timer? _timer;
  int _generation = 0;
  List<MediaTitle> _results = [];
  List<String> _recent = [];
  String _type = '', _preset = '', _audio='', _country='', _language='';
  bool _filtersExpanded = false;
  final Set<String> _genres={};
  String? _error, _next;
  double _minRating=0;
  int _year = 0;
  bool _loading = false, _more = false, _searched = false;
  static const _historyKey = 'filmcase_search_history';

  @override
  void initState() {
    super.initState();
    _restoreHistory();
    final initial = widget.initialQuery?.trim() ?? '';
    if (initial.length >= 2) { _controller.text = initial; WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _search(record: true); }); }
  }

  Future<void> _restoreHistory() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => _recent = FamilyMode.enabled.value ? [] : prefs.getStringList(_historyKey) ?? []);
  }

  Future<void> _saveHistory(List<String> values) async {
    if (!mounted || FamilyMode.enabled.value) return;
    setState(() => _recent = values);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_historyKey, values);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _changed(String value) {
    _timer?.cancel();
    ++_generation;
    setState(() {
      _error = null;
      _loading = false;
      _more = false;
      _searched = false;
      _next = null;
      _results = [];
      _genres.clear();
    });
    if (value.trim().length >= 2) {
      _timer = Timer(const Duration(milliseconds: 450), () {
        if (mounted) _search();
      });
    }
  }

  void _choose(String value) {
    _controller.text = value;
    _controller.selection = TextSelection.collapsed(offset: value.length);
    _search(record: true);
  }

  Future<void> _search({bool append = false, bool record = false}) async {
    _timer?.cancel();
    final q = normalizeCatalogueQuery(_controller.text);
    if (q.length < 2 || (append && (_next == null || _more || _loading))) return;
    final generation = append ? _generation : ++_generation;
    final next = _next;
    setState(() {
      _error = null;
      if (append) {
        _more = true;
      } else {
        _loading = true;
        _more = false;
        _next = null;
        _visitedPages.clear();
        _results = [];
        _genres.clear();
      }
    });
    try {
      final response = append
          ? await _api.getRaw(next!)
          : await _api.getRaw(ApiConstants.endpointTitles, queryParams: {
              'q': q, if (_type.isNotEmpty) 'type': _type,
            });
      if (!mounted || generation != _generation) return;
      if (!response.isSuccessful) throw Exception('خطای جستجو');
      final feed = PaginatedTitles.fromJson(jsonDecode(response.rawBody));
      final merged = <String, MediaTitle>{
        if (append) for (final t in _results) (t.slug ?? t.id?.toString() ?? t.displayTitle): t,
        for (final t in feed.items) (t.slug ?? t.id?.toString() ?? t.displayTitle): t,
      };
      String? following;
      final raw = feed.nextPageUrl;
      if (raw != null && raw.isNotEmpty) {
        final uri = Uri.parse(ApiConstants.baseApiUrl + '/titles').resolve(raw);
        if (uri.origin == Uri.parse(ApiConstants.baseApiUrl).origin) following = uri.toString();
      }
      if(following==null&&feed.page!=null&&feed.lastPage!=null&&feed.page!<feed.lastPage!){
        following=Uri.parse(ApiConstants.baseApiUrl+'/titles').replace(queryParameters:{'q':q,if(_type.isNotEmpty)'type':_type,'page':(feed.page!+1).toString()}).toString();
      }
      if(next!=null)_visitedPages.add(next);
      if (following == next||_visitedPages.contains(following)) following = null;
      setState(() {
        final candidates=merged.values.toList();
        final indexed=candidates.asMap().entries.toList()..sort((a,b){final order=catalogueSearchRank(b.value,q).compareTo(catalogueSearchRank(a.value,q));return order==0?a.key.compareTo(b.key):order;});
        _results=indexed.map((e)=>e.value).toList();
        _next = following;
        _loading = false;
        _more = false;
        _searched = true;
      });
      if (record) {
        await _saveHistory([q, ..._recent.where((s) => s != q)].take(15).toList());
      }
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = 'دریافت نتایج ناموفق بود. دوباره تلاش کنید.';
        _loading = false;
        _more = false;
      });
    }
  }

  List<MediaTitle> get _visible => _results.where((t) {
    if (!FamilyMode.allows(t)) return false;
    if(_audio.isNotEmpty&&!t.hasVariant(_audio))return false;
    if(_country.isNotEmpty&&!t.countries.contains(_country))return false;
    if(_language.isNotEmpty&&!t.languages.contains(_language))return false;
    if (_year > 0 && (t.year ?? 0) < _year) return false;
    if(!matchesCatalogueGenres(t,_genres))return false;
    if(_minRating>0&&(t.rating??0)<_minRating)return false;
    if(isImdbQuery(_controller.text)&&t.imdbId!=null&&normalizeCatalogueQuery(t.imdbId!)!=normalizeCatalogueQuery(_controller.text))return false;
    if (_preset == 'rating' && (t.rating ?? 0) < 8) return false;
    if (_preset == 'recent' && (t.year ?? 0) < DateTime.now().year - 3) return false;
    return true;
  }).toList();

  Widget _chips(List<Widget> children) => SizedBox(
    height: 48,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: children.length,
      separatorBuilder: (_, __) => const SizedBox(width: 8),
      itemBuilder: (_, i) => Center(child: children[i]),
    ),
  );

  void _open(MediaTitle t) {
    final key = t.slug ?? t.id?.toString();
    if (key == null || key.isEmpty || !FamilyMode.allows(t)) return;
    final q = _controller.text.trim();
    if (q.length >= 2) _saveHistory([q, ..._recent.where((s) => s != q)].take(15).toList());
    context.push('/detail/${Uri.encodeComponent(key)}');
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    final genres = _results.where(FamilyMode.allows).expand((t) => t.genres).map((g) => g.name).where((g) => g.isNotEmpty).toSet().take(12).toList();
    final countries=_results.where(FamilyMode.allows).expand((t)=>t.countries).toSet().toList()..sort();
    final hasFilters=_preset.isNotEmpty||_year>0||_genres.isNotEmpty||_minRating>0||_audio.isNotEmpty||_country.isNotEmpty||_language.isNotEmpty;
    final query = _controller.text.trim();
    final suggestions = (FamilyMode.enabled.value?const <String>[]:_recent).where((s) => query.isNotEmpty && s != query && normalizeCatalogueQuery(s).contains(normalizeCatalogueQuery(query))).take(4).toList();
    final width = MediaQuery.sizeOf(context).width;
    final columns = FilmcaseLayout.posterColumns(width);
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [
          Icon(Icons.search_rounded, color: AppColors.primary, size: 27),
          SizedBox(width: 8),
          Text('جستجو', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24)),
        ]),
        actions: [
          IconButton(
            tooltip: 'فیلترهای بیشتر',
            icon: Icon(Icons.tune, color: _filtersExpanded ? AppColors.primary : AppColors.muted),
            onPressed: () => setState(() => _filtersExpanded = !_filtersExpanded),
          ),
        ],
      ),
      body: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 6, 16, 8), child: TextField(
          controller: _controller,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'نام فارسی، انگلیسی یا IMDb ID',
            fillColor: const Color(0xFF242424),
            prefixIcon: const Icon(Icons.search, color: AppColors.primary),
            suffixIcon: query.isEmpty ? null : IconButton(icon: const Icon(Icons.close), tooltip: 'پاک کردن', onPressed: () {
              _controller.clear(); _changed('');
            }),
          ),
          onChanged: _changed,
          onSubmitted: (_) => _search(record: true),
        )),
        _chips([for (final entry in const {'':'همه', 'movie':'فیلم', 'series':'سریال'}.entries)
          ChoiceChip(label: Text(entry.value), selected: _type == entry.key, onSelected: (_) {
            setState(() => _type = entry.key); _search();
          })]),
        if (suggestions.isNotEmpty && !_searched) _chips([
          for (final s in suggestions) ActionChip(avatar: const Icon(Icons.history, size: 15), label: Text(s), onPressed: () => _choose(s)),
        ]),
        if (_results.isNotEmpty && _filtersExpanded) ...[
          _chips([for (final entry in const {'':'همه نتایج','rating':'امتیاز ۸ به بالا','recent':'سه سال اخیر'}.entries)
            ChoiceChip(label: Text(entry.value), selected: _preset == entry.key, onSelected: (_) => setState(() => _preset = entry.key))]),
          _chips([for(final entry in const {'':'همه نسخه‌ها','dub':'دوبله','sub':'زیرنویس'}.entries)ChoiceChip(label:Text(entry.value),selected:_audio==entry.key,onSelected:(_)=>setState(()=>_audio=entry.key))]),
          if(countries.isNotEmpty)_chips([ChoiceChip(label:const Text('همه کشورها'),selected:_country.isEmpty,onSelected:(_)=>setState(()=>_country='')),for(final c in countries)ChoiceChip(label:Text(c),selected:_country==c,onSelected:(_)=>setState(()=>_country=c))]),
          if(_results.where(FamilyMode.allows).expand((t)=>t.languages).toSet().isNotEmpty)_chips([ChoiceChip(label:const Text('همه زبان‌ها'),selected:_language.isEmpty,onSelected:(_)=>setState(()=>_language='')),for(final lang in _results.where(FamilyMode.allows).expand((t)=>t.languages).toSet().toList()..sort())ChoiceChip(label:Text(lang),selected:_language==lang,onSelected:(_)=>setState(()=>_language=lang))]),
          _chips([for (final year in [0,DateTime.now().year-1,2020,2010])
            ChoiceChip(label: Text(year == 0 ? 'همه سال‌ها' : '$year+'), selected: _year == year, onSelected: (_) => setState(() => _year = year))]),
          _chips([for(final score in [0.0,5.0,6.0,7.0,8.0,9.0])ChoiceChip(label:Text(score==0?'همه امتیازها':'امتیاز '+score.toStringAsFixed(0)+'+'),selected:_minRating==score,onSelected:(_)=>setState(()=>_minRating=score))]),
          if (genres.isNotEmpty) _chips([
            ChoiceChip(label: const Text('همه ژانرها'), selected: _genres.isEmpty, onSelected: (_) => setState(()=>_genres.clear())),
            for (final genre in genres) FilterChip(label: Text(genre), selected: _genres.contains(genre), onSelected: (v) => setState((){if(v){_genres.add(genre);}else{_genres.remove(genre);}})),
          ]),
        ],
        if(hasFilters)Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Row(children:[const Expanded(child:Text('فیلتر روی نتایج دریافت‌شده',style:TextStyle(color:AppColors.muted,fontSize:11))),TextButton(onPressed:()=>setState((){_preset='';_year=0;_genres.clear();_minRating=0;_audio='';_country='';_language='';}),child:const Text('حذف فیلترها'))])),
        Expanded(child: _loading ? const FilmcaseLoading() : _error != null && _results.isEmpty
          ? FilmcaseRetry(onRetry:()=>_search(),title:'دریافت نتایج ناموفق بود')
          : query.isEmpty || query.length < 2
            ? ListView(padding: const EdgeInsets.all(16), children: [
                if (!FamilyMode.enabled.value&&_recent.isNotEmpty) ...[
                  Row(children: [const Text('جستجوهای اخیر', style: TextStyle(fontWeight: FontWeight.bold)), const Spacer(),
                    TextButton(onPressed: () => _saveHistory([]), child: const Text('پاک کردن همه'))]),
                  for (final value in _recent) ListTile(
                    leading: const Icon(Icons.history),
                    title: Text(value), onTap: () => _choose(value),
                    trailing: IconButton(icon: const Icon(Icons.close), tooltip: 'حذف', onPressed: () => _saveHistory(_recent.where((s) => s != value).toList())),
                  ),
                ] else const Padding(padding: EdgeInsets.symmetric(vertical:48,horizontal:20),child:Column(children:[Icon(Icons.search_rounded,size:72,color:AppColors.primary),SizedBox(height:18),Text('فیلم یا سریال مورد علاقه‌ات را پیدا کن',textAlign:TextAlign.center,style:TextStyle(fontWeight:FontWeight.bold,fontSize:18)),SizedBox(height:8),Text('برای جستجو حداقل دو حرف وارد کنید',textAlign:TextAlign.center,style:TextStyle(color:AppColors.muted))])),
              ])
            : CustomScrollView(slivers: [
                if (_searched) SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(18, 14, 18, 4), child: Text('${toPersianDigits(visible.length)} نتیجه برای «$query»', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 13)))),
                if (_searched && visible.isEmpty) const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(32), child: FilmcaseEmpty(icon:Icons.search_off,title:'نتیجه‌ای یافت نشد',detail:'نام یا فیلتر دیگری را امتحان کنید.'))),
                SliverPadding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 0), sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, childAspectRatio: 0.54, crossAxisSpacing: 12, mainAxisSpacing: 18),
                  delegate: SliverChildBuilderDelegate((_, i) => FilmcasePosterCard(title: visible[i], onTap: () => _open(visible[i])), childCount: visible.length),
                )),
                if (_more) const SliverToBoxAdapter(child: Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))),
                if (_next != null && !_more) SliverToBoxAdapter(child: Center(child: TextButton(onPressed: () => _search(append: true), child: Text(_error == null ? 'نتایج بیشتر' : 'تلاش مجدد')))),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ])),
      ]),
    );
  }
}

