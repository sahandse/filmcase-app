import '../../core/ui/poster_badges.dart';
import '../../core/ui/filmcase_ui.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api/api_client.dart';
import '../../core/family/family_mode.dart';
import '../../core/api/api_constants.dart';
import '../../core/di/service_locator.dart';
import '../../core/models/filmcase_models.dart';
import '../../core/theme/app_theme.dart';

class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key, required this.type});
  final String type;
  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  late final ApiClient _api = sl<ApiClient>();
  final _scroll = ScrollController();
  final _search = TextEditingController();
  Timer? _debounce;
  List<MediaTitle> _items = [];
  List<Genre> _genres = [];
  Genre? _genre;
  String _audio = '', _sort = 'updated', _country = '';
  Set<String> _saved = {};
  Future<void> _readSaved() async {final prefs=sl<SharedPreferences>();if(mounted)setState(()=>_saved=(prefs.getStringList('filmcase_saved_titles')??[]).toSet());}
  Future<void> _bookmark(MediaTitle title) async {
    if(FamilyMode.enabled.value)return;
    final key=title.slug??title.id?.toString();if(key==null||key.isEmpty)return;
    final prefs=sl<SharedPreferences>();final items=(prefs.getStringList('filmcase_saved_titles')??[]).toSet();
    if(!items.remove(key))items.add(key);
    await prefs.setStringList('filmcase_saved_titles',items.toList());if(mounted)setState(()=>_saved=items);
  }
  String? _next, _error, _moreError;
  bool _loading = true, _more = false, _showSearch = false, _expandedFilters=false;
  int _minYear=0;
  int _mode = 0, _generation = 0;
  double _minRating = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load();
    _loadGenres();
    _readSaved();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.hasClients && _scroll.position.extentAfter < 500 && _moreError == null) {
      _load(append: true);
    }
  }

  Future<void> _loadGenres() async {
    try {
      final result = await _api.getRaw(ApiConstants.endpointGenres);
      if (!result.isSuccessful) return;
      dynamic data = jsonDecode(result.rawBody);
      if (data is Map) data = data['data'] ?? data['genres'] ?? data['items'];
      if (data is Map) data = data['genres'] ?? data['items'];
      if (data is! List || !mounted) return;
      final genres = <Genre>[];
      for (final item in data) {
        if (item is Map) {
          final name = (item['name'] ?? item['title'] ?? '').toString();
          if (name.isEmpty) continue;
          genres.add(Genre(id: int.tryParse('${item['id']}') ?? 0, name: name,
              slug: (item['slug'] ?? item['id'])?.toString()));
        }
      }
      setState(() => _genres = genres);
    } catch (_) {
      // The archive remains usable if its optional genre list is unavailable.
    }
  }

  String _key(MediaTitle title) => title.slug ?? title.id?.toString() ?? title.displayTitle;

  Future<void> _load({bool append = false}) async {
    if (append && (_loading || _more || _next == null)) return;
    final generation = append ? _generation : ++_generation;
    final next = _next;
    setState(() {
      if (append) {
        _more = true;
        _moreError = null;
      } else {
        _loading = true;
        _more = false;
        _error = null;
        _moreError = null;
        _next = null;
      }
    });
    try {
      final query = _search.text.trim();
      final params = <String, String>{
        'type': widget.type,
        if (_genre != null) 'genre': _genre!.slug ?? _genre!.id.toString(),
        if (_audio.isNotEmpty) 'variant': _audio,
        if (_sort == 'rating' || _sort == 'updated') 'sort': _sort,
        if (query.isNotEmpty) 'search': query,
        if (query.isNotEmpty) 'q': query,
      };
      final response = append
          ? await _api.getRaw(next!)
          : await _api.getRaw(ApiConstants.endpointTitles, queryParams: params);
      if (!mounted || generation != _generation) return;
      if (!response.isSuccessful) throw Exception(response.errorMessage ?? 'خطای دریافت اطلاعات');
      final decoded = jsonDecode(response.rawBody);
      final page = PaginatedTitles.fromJson(decoded);
      final merged = <String, MediaTitle>{
        if (append) for (final item in _items) _key(item): item,
        for (final item in page.items) _key(item): item,
      };
      String? following = page.nextPageUrl;
      if (following != null && following.isNotEmpty) {
        final resolved = Uri.parse(ApiConstants.baseApiUrl + '/titles').resolve(following);
        if (resolved.origin != Uri.parse(ApiConstants.baseApiUrl).origin) {
          following = null;
        } else {
          following = resolved.toString();
        }
      }
      if (following == next || (append && merged.length == _items.length)) following = null;
      setState(() {
        _items = merged.values.toList();
        _next = following;
        _loading = false;
        _more = false;
      });
    } catch (e) {
      if (!mounted || generation != _generation) return;
      setState(() {
        if (append) {
          _moreError = 'دریافت صفحه بعد ناموفق بود';
        } else {
          _error = 'دریافت اطلاعات ناموفق بود';
        }
        _loading = false;
        _more = false;
      });
    }
  }

  void _reset() {
    _debounce?.cancel();
    setState(() {
      _genre = null;
      _audio = '';
      _sort = '';
      _country = '';
      _minRating = 0;
      _minYear=0;
      _search.clear();
      _showSearch = false;
    });
    _load();
  }

  List<MediaTitle> get _visible {
    final items = _items.where((t) => FamilyMode.allows(t) && (_country.isEmpty || t.countries.contains(_country)) && (_minRating == 0 || (t.rating ?? 0) >= _minRating)&&(_minYear==0||(t.year??0)>=_minYear)&&(_audio.isEmpty||t.hasVariant(_audio))).toList();
    if(_sort=='updated')return catalogueUpdatedFirst(items);
    if (_sort == 'year') items.sort((a,b) => (b.year ?? 0).compareTo(a.year ?? 0));
    if (_sort == 'title') items.sort((a,b) => a.displayTitle.compareTo(b.displayTitle));
    return items;
  }

  Future<void> _open(MediaTitle item) async {
    final key = item.slug ?? item.id?.toString();
    if (key != null && key.isNotEmpty) {await context.push('/detail/${Uri.encodeComponent(key)}');if(mounted)await _readSaved();}
  }

  Future<void> _filters() async {
    double value = _minRating;
    final result = await showModalBottomSheet<double>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, update) => SafeArea(
        child: Padding(padding: const EdgeInsets.all(20), child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('فیلتر پیشرفته', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Text('حداقل امتیاز: ${value.toStringAsFixed(0)}'),
            Slider(value: value, min: 0, max: 10, divisions: 10, onChanged: (v) => update(() => value = v)),
            ElevatedButton(onPressed: () => Navigator.pop(context, value), child: const Text('اعمال فیلتر')),
          ],
        )),
      )),
    );
    if (result != null && mounted) setState(() => _minRating = result);
  }

  Widget _chips(List<Widget> children) => SizedBox(
    height: 48,
    child: ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      scrollDirection: Axis.horizontal,
      itemCount: children.length,
      separatorBuilder: (_, __) => const SizedBox(width: 8),
      itemBuilder: (_, i) => Center(child: children[i]),
    ),
  );

  Future<void> _quickMenu(MediaTitle t)async{
    if(!FamilyMode.allows(t))return;
    final key=t.slug??t.id?.toString();
    if(key==null||key.isEmpty)return;
    final action=await showModalBottomSheet<String>(context:context,showDragHandle:true,builder:(ctx)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[
      ListTile(title:Text(t.displayTitle,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w800))),
      ListTile(leading:const Icon(Icons.info_outline),title:const Text('جزئیات عنوان'),onTap:()=>Navigator.pop(ctx,'detail')),
      ListTile(leading:const Icon(Icons.play_circle_outline),title:const Text('انتخاب لینک پخش'),onTap:()=>Navigator.pop(ctx,'play')),
      if(!FamilyMode.enabled.value)ListTile(leading:Icon(_saved.contains(key)?Icons.bookmark:Icons.bookmark_border),title:Text(_saved.contains(key)?'حذف از لیست تماشا':'افزودن به لیست تماشا'),onTap:()=>Navigator.pop(ctx,'save')),
    ])));
    if(!mounted||!FamilyMode.allows(t))return;
    if(action=='save'){await _bookmark(t);return;}
    if(action=='detail'){await _open(t);return;}
    if(action=='play'){await context.push(Uri(path:'/detail/'+Uri.encodeComponent(key),queryParameters:{'play':'1'}).toString());if(mounted)await _readSaved();}
  }

  Widget _poster(MediaTitle t, {bool list = false}) {
    final canSave=!FamilyMode.enabled.value&&(t.slug!=null||t.id!=null);
    final saved=_saved.contains(t.slug??t.id?.toString());
    final genre=t.genres.take(2).map((g)=>g.name).join(' • ');
    return Material(
      color:AppColors.surface,
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18),side:const BorderSide(color:AppColors.border)),
      clipBehavior:Clip.antiAlias,
      child:InkWell(
        onTap:()=>_open(t),
        onLongPress:()=>_quickMenu(t),
        child:list?Row(children:[
          SizedBox(width:96,height:144,child:Stack(fit:StackFit.expand,children:[
            CachedNetworkImage(imageUrl:t.posterUrl??'',memCacheWidth:240,maxWidthDiskCache:480,fit:BoxFit.cover,errorWidget:(_,__,___)=>const ColoredBox(color:AppColors.surface,child:Icon(Icons.movie_outlined))),
            PosterBadges(title:t,compact:true),
          ])),
          const SizedBox(width:12),
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
            Text(t.displayTitle,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:15)),
            if(genre.isNotEmpty)...[const SizedBox(height:6),Text(genre,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:AppColors.muted,fontSize:12))],
            if(t.originalTitle!=null&&t.originalTitle!=t.displayTitle)...[const SizedBox(height:4),Text(t.originalTitle!,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:AppColors.muted,fontSize:11))],
          ])),
          if(canSave)IconButton(tooltip:saved?'حذف از لیست تماشا':'افزودن به لیست تماشا',onPressed:()=>_bookmark(t),icon:Icon(saved?Icons.bookmark:Icons.bookmark_border,color:saved?AppColors.primary:AppColors.muted)),
          const Padding(padding:EdgeInsetsDirectional.only(end:8),child:Icon(Icons.chevron_left,color:AppColors.muted)),
        ]):Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Expanded(child:Stack(fit:StackFit.expand,children:[
            CachedNetworkImage(imageUrl:t.posterUrl??'',memCacheWidth:480,maxWidthDiskCache:720,fit:BoxFit.cover,errorWidget:(_,__,___)=>const ColoredBox(color:AppColors.surface,child:Icon(Icons.movie_outlined,size:38,color:AppColors.muted))),
            const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0x22000000),Colors.transparent,Color(0x88000000)],stops:[0,.55,1]))),
            PosterBadges(title:t),
            Positioned(bottom:4,left:4,child:IconButton.filled(style:IconButton.styleFrom(backgroundColor:Colors.black87,foregroundColor:Colors.white),tooltip:'گزینه‌های عنوان',onPressed:()=>_quickMenu(t),icon:const Icon(Icons.more_horiz))),
            Positioned(top:0,bottom:0,left:0,right:0,child:Center(child:Container(width:34,height:34,decoration:BoxDecoration(shape:BoxShape.circle,color:const Color(0x55000000),border:Border.all(color:Colors.white24)),child:const Icon(Icons.play_arrow_rounded,color:Colors.white,size:22)))),
          ])),
          Padding(padding:const EdgeInsetsDirectional.fromSTEB(10,8,4,8),child:Row(children:[
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
              Text(t.displayTitle,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w800,height:1.5)),
              if(genre.isNotEmpty)Text(genre,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:AppColors.muted,fontSize:10,height:1.4)),
            ])),
            if(canSave)IconButton(tooltip:saved?'حذف از لیست تماشا':'افزودن به لیست تماشا',onPressed:()=>_bookmark(t),icon:Icon(saved?Icons.bookmark:Icons.bookmark_border,color:saved?AppColors.primary:AppColors.muted,size:19)),
          ])),
        ]),
      ),
    );
  }

  Widget _featured(MediaTitle t) => Padding(padding:const EdgeInsets.fromLTRB(16,12,16,0),child:InkWell(onTap:()=>_open(t),borderRadius:BorderRadius.circular(18),child:ClipRRect(borderRadius:BorderRadius.circular(18),child:AspectRatio(aspectRatio:2.05,child:Stack(fit:StackFit.expand,children:[CachedNetworkImage(imageUrl: t.backdropUrl??t.posterUrl??'', memCacheWidth: 900, maxWidthDiskCache: 1080,fit:BoxFit.cover,errorWidget:(_,__,___)=>const ColoredBox(color:AppColors.surface)),const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Colors.transparent,Colors.black87]))),Positioned(top:10,right:10,child:Container(padding:const EdgeInsets.all(7),decoration:BoxDecoration(color:AppColors.primary,borderRadius:BorderRadius.circular(8)),child:const Text('پیشنهاد این دسته',style:TextStyle(color:Colors.black,fontWeight:FontWeight.bold,fontSize:11)))),Positioned(bottom:12,left:12,right:12,child:Row(children:[Expanded(child:Text(t.displayTitle,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:19,fontWeight:FontWeight.bold))),const Icon(Icons.arrow_circle_left_outlined,color:AppColors.primary,size:38)]))])))));

  @override
  Widget build(BuildContext context) {
    final items = _visible;
    final width = MediaQuery.sizeOf(context).width;
    final columns = FilmcaseLayout.posterColumns(width,dense:_mode==1);
    final countries = _items.where(FamilyMode.allows).expand((t)=>t.countries).toSet().toList()..sort();
    final active = _minYear>0 || _country.isNotEmpty || _genre != null || _audio.isNotEmpty || _sort.isNotEmpty || _minRating > 0 || _search.text.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.type == 'movie' ? 'فیلم‌ها' : 'سریال‌ها'),
        actions: [
          IconButton(tooltip: 'جستجو', icon: const Icon(Icons.search), onPressed: () => setState(() => _showSearch = !_showSearch)),
          if (items.isNotEmpty) IconButton(tooltip: 'انتخاب تصادفی', icon: const Icon(Icons.casino_outlined, color: AppColors.primary), onPressed: () => _open(items[Random().nextInt(items.length)])),
          PopupMenuButton<String>(tooltip: 'مرتب‌سازی', icon: const Icon(Icons.sort), onSelected: (s) {setState(() => _sort = s); _load();},
            itemBuilder: (_) => const [
              PopupMenuItem(value: '', child: Text('پیش‌فرض')),
              PopupMenuItem(value: 'rating', child: Text('بیشترین امتیاز')),
              PopupMenuItem(value: 'updated', child: Text('آخرین بروزرسانی')),
              PopupMenuItem(value: 'year', child: Text('سال انتشار')),
              PopupMenuItem(value: 'title', child: Text('نام')),
            ]),
          IconButton(tooltip: 'فیلترهای بیشتر', icon: Icon(Icons.tune,color:_expandedFilters?AppColors.primary:null), onPressed: ()=>setState(()=>_expandedFilters=!_expandedFilters)),
          IconButton(tooltip: 'نوع نمایش', icon: Icon(_mode == 2 ? Icons.view_list : Icons.grid_view), onPressed: () => setState(() => _mode = (_mode + 1) % 3)),
        ],
      ),
      body: Column(children: [
        if (_showSearch) Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 8), child: TextField(
          controller: _search,
          decoration: const InputDecoration(hintText: 'جستجو در آرشیو', prefixIcon: Icon(Icons.search)),
          onChanged: (_) {
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 450), () {if (mounted) _load();});
          },
        )),
        _chips([
          FilterChip(avatar:const Icon(Icons.workspace_premium,color:Color(0xFFF5C518),size:18),label:const Text('امتیاز ۸ به بالا'),selected:_minRating==8,onSelected:(v)=>setState(()=>_minRating=v?8:0)),
          FilterChip(avatar:const Icon(Icons.local_fire_department,color:AppColors.primary,size:18),label:const Text('تازه‌ترین‌ها'),selected:_sort=='updated',onSelected:(v){setState(()=>_sort=v?'updated':'');_load();}),
          FilterChip(avatar:const Icon(Icons.mic,color:Colors.green,size:18),label:const Text('دوبله منتخب'),selected:_audio=='dub'&&_sort=='rating',onSelected:(v){setState((){_audio=v?'dub':'';_sort=v?'rating':'';});_load();}),
        ]),
        _chips([for (final entry in const {'':'همه نسخه‌ها', 'dub':'دوبله فارسی', 'sub':'زیرنویس فارسی'}.entries)
          ChoiceChip(label: Text(entry.value), selected: _audio == entry.key, onSelected: (_) {setState(() => _audio = entry.key); _load();})]),
        if(_expandedFilters)...[
        _chips([for(final year in [0,DateTime.now().year-1,2020,2010])ChoiceChip(label:Text(year==0?'همه سال‌ها':'از $year'),selected:_minYear==year,onSelected:(_)=>setState(()=>_minYear=year)),ActionChip(avatar:const Icon(Icons.star_outline,size:16),label:Text(_minRating==0?'حداقل امتیاز':'امتیاز ${_minRating.toStringAsFixed(0)}+'),onPressed:_filters)]),
        if (_genres.isNotEmpty) _chips([
          ChoiceChip(label: const Text('همه'), selected: _genre == null, onSelected: (_) {setState(() => _genre = null); _load();}),
          for (final genre in _genres) ChoiceChip(label: Text(genre.name), selected: _genre == genre, onSelected: (_) {setState(() => _genre = genre); _load();}),
        ]),
        if(countries.isNotEmpty) _chips([
          ChoiceChip(label:const Text('همه کشورها'),selected:_country.isEmpty,onSelected:(_)=>setState(()=>_country='')),
          for(final country in countries) ChoiceChip(label:Text(country),selected:_country==country,onSelected:(_)=>setState(()=>_country=country)),
        ]),
        ],
        if (!_loading) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [
          Expanded(child:Text('${items.length} عنوان • ${active?'فیلتر فعال':'همه عناوین'}',maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:AppColors.muted,fontSize:12))),
          if (active) TextButton(onPressed: _reset, child: const Text('حذف فیلترها')),
        ])),
        Expanded(child: _loading ? const FilmcaseLoading() : _error != null
          ? FilmcaseRetry(onRetry:()=>_load())
          : RefreshIndicator(onRefresh: () => _load(), child: CustomScrollView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (items.isEmpty) const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(32), child: FilmcaseEmpty(icon:Icons.search_off,title:'عنوانی یافت نشد',detail:'فیلترهای دیگر را امتحان کنید.'))),
              if (items.isNotEmpty && _mode == 0 && !active) SliverToBoxAdapter(child: _featured(items.first)),
              if (_mode == 2)
                SliverPadding(padding: const EdgeInsets.all(16), sliver: SliverList(delegate: SliverChildBuilderDelegate(
                  (_, i) => Padding(padding: const EdgeInsets.only(bottom: 12), child: _poster(items[i], list: true)), childCount: items.length)))
              else
                SliverPadding(padding: const EdgeInsets.all(16), sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, childAspectRatio: _mode == 1 ? 0.48 : 0.55, crossAxisSpacing: 12, mainAxisSpacing: 14),
                  delegate: SliverChildBuilderDelegate((_, i) => _poster(items[i]), childCount: items.length))),
              if (_more) const SliverToBoxAdapter(child: Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))),
              if (_next != null && !_more) SliverToBoxAdapter(child: Center(child: TextButton(
                onPressed: () => _load(append: true), child: Text(_moreError ?? 'بارگذاری بیشتر')))),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ))),
      ]),
    );
  }
}
