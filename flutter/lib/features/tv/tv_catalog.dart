import 'package:shared_preferences/shared_preferences.dart';
import '../history/watch_history.dart';
import '../../core/ui/poster_badges.dart';
import '../../core/ui/filmcase_ui.dart';
import 'dart:convert';
import '../ads/filmcase_home_ad.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_constants.dart';
import '../../core/di/service_locator.dart';
import '../../core/models/filmcase_models.dart';
import '../../core/search/catalogue_search.dart';
import '../../core/family/family_mode.dart';

class TvDevice {
  static bool active = false;
  static Future<void> init() async {
    try { active = await const MethodChannel('filmcase/device').invokeMethod<bool>('isTv') ?? false; } catch (_) {}
  }
}

class TvShell extends StatelessWidget {
  const TvShell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF181818),
    body: SafeArea(child: Row(children: [
      SizedBox(width: MediaQuery.sizeOf(context).height < 500 ? 62 : 76, child: LayoutBuilder(builder: (context, bounds) {
        final compact = bounds.maxHeight < 500;
        return Column(children: [
        SizedBox(height: compact ? 8 : 22),
        Image.asset('assets/images/filmcase_logo.png', width: compact ? 32 : 44, height: compact ? 32 : 44),
        SizedBox(height: compact ? 6 : 26),
        if (!FamilyMode.enabled.value) _nav(context, '/imdb', Icons.diamond_outlined, 'مرکز سینمایی'),
        _nav(context, '/search', Icons.search, 'جستجو'),
        _nav(context, '/home', Icons.home, 'خانه'),
        _nav(context, '/movies', Icons.list, 'فیلم‌ها'),
        _nav(context, '/series', Icons.tv, 'سریال‌ها'),
        const Spacer(),
        _nav(context, '/family', Icons.family_restroom, 'حالت کودک'),
        if (!FamilyMode.enabled.value) _nav(context, '/profile', Icons.person, 'پروفایل'),
        SizedBox(height: compact ? 4 : 12),
      ]);
      })),
      Expanded(child: child),
    ])),
  );
  Widget _nav(BuildContext context, String path, IconData icon, String label) => Padding(
    padding: EdgeInsets.all(MediaQuery.sizeOf(context).height < 500 ? 2 : 6),
    child: TvFocusTile(selected: location == path, onPressed: () => context.go(path), child: SizedBox(height: MediaQuery.sizeOf(context).height < 500 ? 36 : 48, width: 54, child: Tooltip(message: label, child: Column(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(icon,size:22),Text(label,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:9))])))),
  );
}

class _TvMenuIntent extends Intent {const _TvMenuIntent();}

class TvFocusTile extends StatefulWidget {
  const TvFocusTile({super.key, required this.child, required this.onPressed, this.onFocus, this.selected = false, this.autofocus = false, this.fill = Colors.transparent, this.focusNode,this.enlarge=false,this.enabled=true,this.onMenu});
  final Widget child;
  final VoidCallback onPressed;
  final VoidCallback? onMenu;
  final ValueChanged<bool>? onFocus;
  final bool selected, autofocus,enlarge,enabled;
  final Color fill;
  final FocusNode? focusNode;
  @override
  State<TvFocusTile> createState() => _TvFocusTileState();
}
class _TvFocusTileState extends State<TvFocusTile> {
  bool focused = false;
  late final FocusNode _ownedFocus=FocusNode(debugLabel:'TV tile');
  FocusNode get _node=>widget.focusNode??_ownedFocus;
  void _activate(){if(widget.enabled)widget.onPressed();}
  @override
  void dispose(){_ownedFocus.dispose();super.dispose();}
  int _focusGeneration=0;
  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    focusNode:_node,
    enabled:widget.enabled,
    autofocus: widget.autofocus&&widget.enabled,
    onFocusChange: (value) {
      if(!mounted)return;
      setState(() => focused = value);
      final gen=++_focusGeneration;
      if(value) WidgetsBinding.instance.addPostFrameCallback((_) {
        if(!mounted||gen!=_focusGeneration||!focused)return;
        widget.onFocus?.call(true);
        if(Scrollable.maybeOf(context)!=null)Scrollable.ensureVisible(context,duration:FilmcaseLayout.motion(context,milliseconds:120),alignment:.5);
      }); else widget.onFocus?.call(false);
    },
    shortcuts: {const SingleActivator(LogicalKeyboardKey.select): const ActivateIntent(),const SingleActivator(LogicalKeyboardKey.enter):const ActivateIntent(),if(widget.onMenu!=null)const SingleActivator(LogicalKeyboardKey.contextMenu):const _TvMenuIntent()},
    actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) { _activate(); return null; }),if(widget.onMenu!=null)_TvMenuIntent:CallbackAction<_TvMenuIntent>(onInvoke:(_){if(widget.enabled)widget.onMenu?.call();return null;})},
    child: GestureDetector(onTap: widget.enabled?_activate:null,onLongPress:widget.enabled?widget.onMenu:null, child: AnimatedScale(scale:focused&&widget.enlarge?1.025:1,duration:FilmcaseLayout.motion(context,milliseconds:120),child:AnimatedContainer(
      duration: FilmcaseLayout.motion(context,milliseconds:120),
      decoration: BoxDecoration(color: focused || widget.selected ? const Color(0xFF22263B) : widget.fill, borderRadius: BorderRadius.circular(10), border: Border.all(color: focused ? const Color(0xFF9BA8FF) : Colors.transparent, width: 3)),
      child: widget.child,
    ))),
  );
}

class TvCatalog extends StatefulWidget {
  const TvCatalog({super.key, this.type = '', this.search = false, this.initialQuery = ''});
  final String type;
  final bool search;
  final String initialQuery;
  @override
  State<TvCatalog> createState() => _TvCatalogState();
}
class _TvCatalogState extends State<TvCatalog> {
  List<MediaTitle> items = [];
  List<HomeSection> sections = [];
  MediaTitle? selected;
  bool loading = false, latin = false, keyboard = true, more = false;
  String? error, next;
  List<CatalogueSearchCursor> searchCursors = const [];
  String searchVariant = '';
  int searchYear = 0;
  bool get canLoadMore => widget.search ? searchCursors.isNotEmpty : next != null;
  String query = '', sort = 'updated', variant = '', age = '', country = '';
  bool numeric = false, shift = false, showFilters=false;
  int releaseYear=0;
  List<MediaTitle> featured=[];
  int featuredIndex=0;
  double minRating = 0;
  Genre? genre;
  List<Genre> genres = [];
  final resultFocus = FocusNode();
  final firstResultFocus=FocusNode(debugLabel:'First TV result');
  final queryFocus = FocusNode();
  int generation = 0;
  final scroll = ScrollController();
  bool get home => widget.type.isEmpty && !widget.search;
  @override
  void initState() { super.initState(); query = widget.initialQuery; if (!widget.search || normalizeCatalogueQuery(query).length >= 2) { keyboard = false; load(); } if (!home && !widget.search) loadGenres(); }
  @override
  void dispose() { scroll.dispose(); resultFocus.dispose(); firstResultFocus.dispose(); queryFocus.dispose(); super.dispose(); }
  Future<void> load({bool append = false}) async {
    if (append && (loading || more || !canLoadMore)) return;
    final gen = ++generation;
    final searchTerm = query;
    setState(() {
      loading = !append; more = append; error = null;
      if (!append) { next = null; items = []; searchCursors = const []; }
    });
    try {
      final api = sl<ApiClient>();
      if (widget.search) {
        final page = await loadCatalogueSearch(
          api, searchTerm, cursors: append ? searchCursors : null,
        );
        if (!mounted || gen != generation) return;
        setState(() {
          items = mergeCatalogueSearch(
            append ? items : const <MediaTitle>[],
            page.items.where(FamilyMode.allows), searchTerm,
          );
          searchCursors = page.next;
          loading = false;
          more = false;
        });
        if (!keyboard && !append) WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || gen != generation || keyboard) return;
          (visible.isNotEmpty ? firstResultFocus : queryFocus).requestFocus();
        });
        return;
      }
      final response = home ? await api.getRaw('/home') : append ? await api.getRaw(next!) : await api.getRaw('/titles', queryParams: {if (widget.type.isNotEmpty) 'type': widget.type, if (query.trim().isNotEmpty) 'q': query.trim(), if (query.trim().isNotEmpty) 'search': query.trim(), 'sort': sort, if (genre != null) 'genre': genre!.slug ?? genre!.id.toString(), if (variant.isNotEmpty) 'variant': variant});
      if (!response.isSuccessful) throw StateError('request');
      final decoded = jsonDecode(response.rawBody);
      if (!mounted || gen != generation) return;
      if (home) {
        final feed = HomeFeed.fromJson(decoded);
        featured=feed.banners.where(FamilyMode.allows).where((t)=>t.slug!=null&&t.posterUrl?.isNotEmpty==true).toList();
        featuredIndex=0;
        final groups = feed.sections;
        sections = groups.map((s) => HomeSection(title: s.title, items: s.items.where(FamilyMode.allows).toList())).where((s) => s.items.isNotEmpty).toList();
        items = [...featured,...sections.expand((s) => s.items)];
      } else {
        final page = PaginatedTitles.fromJson(decoded);
        final unique = <String,MediaTitle>{if (append) for (final t in items) (t.slug ?? t.displayTitle): t, for (final t in page.items.where(FamilyMode.allows)) (t.slug ?? t.displayTitle): t};
        items = unique.values.toList();
        final raw = page.nextPageUrl;
        final uri = raw == null ? null : Uri.parse(ApiConstants.baseApiUrl+'/titles').resolve(raw);
        final candidate = uri != null && uri.origin == Uri.parse(ApiConstants.baseApiUrl).origin ? uri.toString() : null;
        next = (candidate == next && append) ? null : candidate;
      }
      setState(() { selected = append && selected != null ? selected : items.isEmpty ? null : items.first; loading = false; more = false; });
    } catch (_) {
      if (mounted && gen == generation) setState(() { loading = false; more = false; error = 'دریافت اطلاعات ناموفق بود'; });
    }
  }
  Future<void> open(MediaTitle t) async {
    if(t.slug==null||!FamilyMode.allows(t))return;
    final previous=FocusManager.instance.primaryFocus;
    await context.push('/detail/'+Uri.encodeComponent(t.slug!));
    if(!mounted||!FamilyMode.allows(t))return;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(mounted&&previous?.context!=null&&previous!.canRequestFocus)previous.requestFocus();
    });
  }
  Widget continueRail(){
    if(FamilyMode.enabled.value)return const SizedBox.shrink();
    return ValueListenableBuilder<int>(valueListenable:WatchHistory.revision,builder:(context,_,__){
      if(FamilyMode.enabled.value)return const SizedBox.shrink();
      final prefs=sl<SharedPreferences>();
      final entries=WatchHistory.continueWatching(prefs);
      if(entries.isEmpty)return const SizedBox.shrink();
      return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Padding(padding:EdgeInsets.symmetric(horizontal:20,vertical:8),child:Text('ادامه تماشا',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold))),
        SizedBox(height:164,child:ListView.separated(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:16),itemCount:entries.length,separatorBuilder:(_,__)=>const SizedBox(width:12),itemBuilder:(context,i){
          final entry=entries[i];
          final id=entry['key'] as String;
          final metadata=WatchHistory.continueMetadata(entry);
          return SizedBox(key:ValueKey(id),width:225,child:Column(children:[
            Expanded(child:TvFocusTile(onPressed:() async {
              if(FamilyMode.enabled.value)return;
              final previous=FocusManager.instance.primaryFocus;
              await context.push(Uri(pathSegments:['','detail',entry['slug'] as String],queryParameters:{'resume':id}).toString());
              if(mounted && !FamilyMode.enabled.value)WidgetsBinding.instance.addPostFrameCallback((_) {
                if(mounted&&previous?.context!=null&&previous!.canRequestFocus)previous.requestFocus();
              });
            },child:Column(children:[
              Expanded(child:Stack(fit:StackFit.expand,children:[
                CachedNetworkImage(imageUrl:entry['poster']?.toString()??'',memCacheWidth:360,fit:BoxFit.cover,errorWidget:(_,__,___)=>const ColoredBox(color:Color(0xFF252525))),
                const Center(child:Icon(Icons.play_circle_outline,size:32)),
                Positioned(bottom:0,left:0,right:0,child:LinearProgressIndicator(value:WatchHistory.progress(entry),minHeight:4)),
              ])),
              Padding(padding:const EdgeInsets.all(4),child:Text(entry['title']?.toString()??'',maxLines:1,overflow:TextOverflow.ellipsis)),
              if(metadata.isNotEmpty)Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:Text(metadata,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:11))),
            ]))),
            TvFocusTile(onPressed:() async {
              if(FamilyMode.enabled.value)return;
              FocusManager.instance.primaryFocus?.nextFocus();
              await WatchHistory.dismissFromContinue(prefs,id);
            },child:const Padding(padding:EdgeInsets.symmetric(horizontal:10,vertical:3),
              child:Text('حذف از ادامه تماشا',style:TextStyle(fontSize:12)))),
          ]));
        })),
      ]);
    });
  }
  Future<void> quickMenu(MediaTitle t)async{
    if(t.slug==null||!FamilyMode.allows(t))return;
    final prefs=sl<SharedPreferences>();
    final saved=(prefs.getStringList('filmcase_saved_titles')??[]).contains(t.slug);
    final action=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:Text(t.displayTitle),content:SizedBox(width:360,child:Column(mainAxisSize:MainAxisSize.min,children:[
      for(final entry in {'detail':'جزئیات عنوان','play':'انتخاب لینک پخش',if(!FamilyMode.enabled.value)'save':saved?'حذف از لیست تماشا':'افزودن به لیست تماشا'}.entries)
        TvFocusTile(autofocus:entry.key=='detail',onPressed:()=>Navigator.pop(ctx,entry.key),child:Padding(padding:const EdgeInsets.all(14),child:Text(entry.value))),
    ]))));
    if(!mounted||!FamilyMode.allows(t))return;
    if(action=='detail'){await open(t);return;}
    if(action=='play'){await context.push(Uri(pathSegments:['','detail',t.slug!],queryParameters:{'play':'1'}).toString());return;}
    if(action=='save'&&!FamilyMode.enabled.value){
      final values=(prefs.getStringList('filmcase_saved_titles')??[]).toSet();
      if(!values.remove(t.slug!))values.add(t.slug!);
      await prefs.setStringList('filmcase_saved_titles',values.toList());
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('لیست تماشا به‌روز شد')));
    }
  }
  Widget poster(MediaTitle t, {bool autofocus = false,FocusNode? focusNode}) => TvFocusTile(
    key:ValueKey(t.slug??t.id??t.displayTitle),focusNode:focusNode,enlarge:true,
    autofocus: autofocus, onMenu:()=>quickMenu(t),onPressed: () => open(t), onFocus: (focused) { if (focused && mounted && selected!=t && home) setState(() => selected = t); },
    child: Column(children: [
      Expanded(child:ClipRRect(borderRadius:BorderRadius.circular(10),child:Stack(fit:StackFit.expand,children:[
        CachedNetworkImage(imageUrl:t.posterUrl??'',memCacheWidth:480,maxWidthDiskCache:720,fit:BoxFit.cover,errorWidget:(_,__,___)=>const ColoredBox(color:Color(0xFF252525),child:Icon(Icons.movie_outlined))),
        PosterBadges(title:t),
      ]))),
      const SizedBox(height: 6),
      Text(t.displayTitle, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14,fontWeight:FontWeight.w700)),
      if(t.year!=null||t.genres.isNotEmpty)Text([if(t.year!=null)t.year.toString(),if(t.genres.isNotEmpty)t.genres.first.name].join(' • '),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:11,color:Colors.white60)),
    ]),
  );
  bool homeMatches(MediaTitle t)=>FamilyMode.allows(t)&&(releaseYear==0||t.year==releaseYear);
  Widget hero(double height) {
    final safe = featured.where(FamilyMode.allows).toList();
    if (safe.isEmpty) return const SizedBox.shrink();
    final index = featuredIndex % safe.length;
    final t = safe[index];
    final compact = height < 220;
    return SizedBox(height: height, child: Stack(fit: StackFit.expand, children: [
      const ColoredBox(color: Color(0xFF181818)),
      CachedNetworkImage(imageUrl: t.posterUrl!, memCacheWidth: 1080,
        maxWidthDiskCache: 1920, fit: BoxFit.cover, alignment: Alignment.centerLeft,
        errorWidget: (_, __, ___) => const SizedBox.shrink()),
      const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
        begin: Alignment.centerRight, end: Alignment.centerLeft,
        colors: [Color(0xFF181818), Color(0xDE181818), Color(0xC0181818)]))),
      Padding(
        padding: EdgeInsets.fromLTRB(compact ? 12 : 28, compact ? 8 : 18,
          compact ? 12 : 28, safe.length > 1 ? 46 : 14),
        child: Row(textDirection: TextDirection.ltr, children: [
          Expanded(child: CachedNetworkImage(imageUrl: t.posterUrl!, memCacheWidth: 1080,
            maxWidthDiskCache: 1920, fit: BoxFit.contain,
            errorWidget: (_, __, ___) => const Center(child: Icon(Icons.movie_outlined)))),
          const SizedBox(width: 16),
          Expanded(child: Align(alignment: Alignment.centerRight, child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.displayTitle, style: TextStyle(fontSize: compact ? 17 : 30,
                fontWeight: FontWeight.bold), maxLines: compact ? 1 : 2,
                overflow: TextOverflow.ellipsis),
              if (!compact) ...[
                const SizedBox(height: 5),
                Text([if (t.rating != null) '★ ${t.rating!.toStringAsFixed(1)}',
                  if (t.year != null) t.year.toString()].join('  •  '),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFFF5C518))),
                if (t.overview?.isNotEmpty == true) Flexible(child: Text(t.overview!,
                  maxLines: 3, overflow: TextOverflow.ellipsis)),
              ],
              const SizedBox(height: 4),
              TvFocusTile(autofocus: true, onPressed: () => open(t),
                child: const Padding(padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Text('جزئیات و تماشا', maxLines: 1, overflow: TextOverflow.ellipsis))),
            ],
          ))),
        ]),
      ),
      if (safe.length > 1) Positioned(left: 14, bottom: 3, child: Row(children: [
        TvFocusTile(onPressed: () => setState(() => featuredIndex = (index - 1 + safe.length) % safe.length),
          child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.chevron_right, semanticLabel: 'پیشنهاد قبلی'))),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Text('${index + 1} / ${safe.length}')),
        TvFocusTile(onPressed: () => setState(() => featuredIndex = (index + 1) % safe.length),
          child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.chevron_left, semanticLabel: 'پیشنهاد بعدی'))),
      ])),
    ]));
  }
  Future<void> loadGenres() async {
    try {
      final result = await sl<ApiClient>().getRaw('/genres');
      if (!result.isSuccessful) return;
      dynamic data = jsonDecode(result.rawBody);
      if (data is Map) data = data['data'] ?? data['genres'] ?? data['items'];
      if (data is Map) data = data['genres'] ?? data['items'];
      if (data is! List || !mounted) return;
      final found = <Genre>[];
      for (final item in data) {
        if (item is Map) {
          final name = (item['name'] ?? item['title'] ?? '').toString();
          if (name.isNotEmpty) found.add(Genre(id: int.tryParse(item['id'].toString()) ?? 0, name: name, slug: (item['slug'] ?? item['id'])?.toString()));
        }
      }
      setState(() => genres = found);
    } catch (_) {}
  }

  List<MediaTitle> get visible => items.where((t) => FamilyMode.allows(t) &&
      (!widget.search || matchesCatalogueRelease(t, variant: searchVariant, year: searchYear)) && (minRating == 0 || (t.rating ?? 0) >= minRating) && (country.isEmpty||t.countries.contains(country)) && (variant.isEmpty||t.hasVariant(variant)) && (age.isEmpty || (t.ageRating ?? '').trim().toUpperCase() == age)).toList();

  Future<void> pickFilter(String title, Map<String,String> values, String current, ValueChanged<String> apply) async {
    final result = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF181818), title: Text(title),
      content: SizedBox(width: 420, height: 300, child: ListView(children: [
        for (final entry in values.entries) TvFocusTile(autofocus: entry.key == current, selected: entry.key == current, onPressed: () => Navigator.pop(ctx, entry.key), child: Padding(padding: const EdgeInsets.all(14), child: Text(entry.value))),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف'))],
    ));
    if (mounted && result != null) apply(result);
  }

  Widget filterBar() {
    final ratings = <String,String>{'0':'همه', '6':'۶ به بالا', '7':'۷ به بالا', '8':'۸ به بالا', '9':'۹ به بالا'};
    final countries=<String,String>{'':'همه',for(final t in items)for(final name in t.countries)name:name};
    final ages = <String,String>{'':'همه', for (final t in items) if ((t.ageRating ?? '').trim().isNotEmpty) t.ageRating!.trim().toUpperCase(): t.ageRating!.trim().toUpperCase()};
    Widget filter(String label, IconData icon, VoidCallback action, bool active) => Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: TvFocusTile(selected: active, onPressed: action, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 17), const SizedBox(width: 5), Text(label)]))));
    return SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(10), child: Row(children: [
      Padding(padding: const EdgeInsets.all(10), child: Text(widget.type == 'series' ? 'سریال‌ها' : 'فیلم‌های جدید', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
      filter(sort == 'rating' ? 'امتیاز IMDb' : 'مرتب‌سازی', Icons.sort, () => pickFilter('مرتب‌سازی', {'updated':'جدیدترین', 'rating':'امتیاز IMDb'}, sort, (v) { setState(() => sort = v); load(); }), sort != 'updated'),
      if (genres.isNotEmpty) filter(genre?.name ?? 'ژانر', Icons.local_offer_outlined, () => pickFilter('ژانر', {'':'همه', for (final g in genres) (g.slug ?? g.id.toString()): g.name}, genre == null ? '' : (genre!.slug ?? genre!.id.toString()), (v) { setState(() { genre = v.isEmpty ? null : genres.firstWhere((g) => (g.slug ?? g.id.toString()) == v); }); load(); }), genre != null),
      filter(variant == 'dub' ? 'دوبله' : variant == 'sub' ? 'زیرنویس' : 'نوع', Icons.closed_caption_outlined, () => pickFilter('نوع نسخه', {'':'همه','dub':'دوبله فارسی','sub':'زیرنویس فارسی'}, variant, (v) { setState(() => variant = v); load(); }), variant.isNotEmpty),
      if(countries.length>1)filter(country.isEmpty?'کشور':country,Icons.public,()=>pickFilter('کشور (صفحات دریافت‌شده)',countries,country,(v)=>setState(()=>country=v)),country.isNotEmpty),
      if (ages.length > 1) filter(age.isEmpty ? 'رده سنی' : age, Icons.family_restroom, () => pickFilter('رده سنی (صفحات دریافت‌شده)', ages, age, (v) => setState(() => age = v)), age.isNotEmpty),
      filter(minRating == 0 ? 'امتیاز' : minRating.toStringAsFixed(0) + '+', Icons.star_border, () => pickFilter('امتیاز (صفحات دریافت‌شده)', ratings, minRating.toStringAsFixed(0), (v) => setState(() => minRating = double.tryParse(v) ?? 0)), minRating > 0),
      filter('پاک کردن', Icons.delete_outline, () { setState(() { sort = 'updated'; variant = ''; age = ''; country = ''; minRating = 0; genre = null; }); load(); }, false),
    ]));
  }

  Widget searchFilterBar() {
    final years = catalogueResultYears(items.where(FamilyMode.allows));
    const variants = {'': 'همه نسخه‌ها', 'dub': 'دوبله', 'sub': 'زیرنویس'};
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Wrap(spacing: 8, runSpacing: 4, children: [
        TvFocusTile(
          selected: searchVariant.isNotEmpty,
          onPressed: () => pickFilter('نوع نسخه', variants, searchVariant,
            (value) => setState(() => searchVariant = value)),
          child: Padding(padding: const EdgeInsets.all(8), child: Text(variants[searchVariant]!)),
        ),
        TvFocusTile(
          selected: searchYear != 0,
          onPressed: () => pickFilter('سال انتشار', {
            '0': 'همه سال‌ها',
            for (final year in years) '$year': '$year',
          }, '$searchYear', (value) => setState(() => searchYear = int.tryParse(value) ?? 0)),
          child: Padding(padding: const EdgeInsets.all(8),
            child: Text(searchYear == 0 ? 'سال انتشار' : '$searchYear')),
        ),
        if (searchVariant.isNotEmpty || searchYear != 0) TvFocusTile(
          onPressed: () => setState(() { searchVariant = ''; searchYear = 0; }),
          child: const Padding(padding: EdgeInsets.all(8), child: Text('حذف فیلترها')),
        ),
      ]),
    );
  }

  void submitSearch() {
    if (normalizeCatalogueQuery(query).length < 2) return;
    setState(() => keyboard = false);
    load();
  }

  Widget keys() {
    final letters = numeric ? ['1234567890','@#&()-_+','!?:/'] : latin ? ['qwertyuiop','asdfghjkl','zxcvbnm'] : ['آابپتثجچحخد','ذرزژسشصضطظ','عغفقکگلمنوهی'];
    Widget key(String label, VoidCallback action, {int flex = 1, bool first = false}) => Expanded(flex: flex, child: Padding(padding: const EdgeInsets.all(3), child: TvFocusTile(
      autofocus: first, fill: const Color(0xFF323232), onPressed: action,
      child: SizedBox(height: MediaQuery.sizeOf(context).height < 500 ? 28 : 37, child: Center(child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)))),
    )));
    return Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760), child: Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(color: const Color(0xFF222222), borderRadius: BorderRadius.circular(20)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (int i = 0; i < letters.length; i++) Row(children: [
          for (int j = 0; j < letters[i].length; j++) key(shift && latin ? letters[i][j].toUpperCase() : letters[i][j], () { if (query.length < 120) setState(() { query += shift && latin ? letters[i][j].toUpperCase() : letters[i][j]; shift = false; }); }, first: i == 0 && j == 0),
          if (i == letters.length - 1) key('⌫', () => setState(() { if (query.isNotEmpty) query = query.substring(0, query.length - 1); })),
        ]),
        Row(children: [
          key(numeric ? 'ABC' : '123', () => setState(() => numeric = !numeric)),
          key(latin ? 'FA' : 'EN', () => setState(() { latin = !latin; numeric = false; shift = false; })),
          if (latin && !numeric) key('Shift', () => setState(() => shift = !shift)),
          key('SPACE', () => setState(() { if (query.length < 120) query += ' '; }), flex: 3),
          key('.', () => setState(() { if (query.length < 120) query += '.'; })),
          key('جستجو', submitSearch, flex: 2),
          key('بستن', () { setState(() => keyboard = false); queryFocus.requestFocus(); }, flex: 2),
        ]),
      ]),
    )));
  }
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final columns = box.maxWidth < 680 ? 4 : box.maxWidth < 1050 ? 5 : box.maxWidth < 1550 ? 6 : 8;
    final cardWidth = ((box.maxWidth - 32 - (columns - 1) * 12) / columns).clamp(60.0, 260.0).toDouble();
    final cardHeight = cardWidth * 1.5 + 58;
    final homeItems=items.where(FamilyMode.allows).toList();
    final genreSections=homeGenreSections(homeItems.where(homeMatches));
    final years=homeItems.map((t)=>t.year).whereType<int>().toSet().toList()..sort((a,b)=>b.compareTo(a));
    final updated=recentlyUpdatedTitles(homeItems.where(homeMatches));
    final homeSections=[if(updated.isNotEmpty)HomeSection(title:'آخرین بروزرسانی‌ها',items:updated),...sections.map((s)=>HomeSection(title:s.title,items:catalogueUpdatedFirst(s.items.where(homeMatches)))).where((s)=>s.items.isNotEmpty),...genreSections.where((g)=>!sections.any((s)=>s.title.trim()==g.title))];
    return Column(children: [
      if (widget.search) Padding(padding: const EdgeInsets.all(14), child: Row(children: [
        Expanded(child: OutlinedButton.icon(focusNode: queryFocus, onPressed: () => setState(() => keyboard = !keyboard), icon: const Icon(Icons.search), label: Text(query.isEmpty ? 'جستجو...' : query, maxLines: 1, overflow: TextOverflow.ellipsis))),
        IconButton(tooltip: 'پاک کردن جستجو', onPressed: () { ++generation; setState(() { query = ''; items = []; next = null; searchCursors = const []; loading = false; more = false; error = null; keyboard = true; }); }, icon: const Icon(Icons.clear)),
      ])),
      if(!home&&!widget.search)Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:4),child:Row(children:[Expanded(child:Text(widget.type=='series'?'آرشیو سریال‌ها':'آرشیو فیلم‌ها',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18))),TvFocusTile(selected:showFilters,onPressed:()=>setState(()=>showFilters=!showFilters),child:Padding(padding:const EdgeInsets.all(8),child:Row(children:[const Icon(Icons.tune,size:18),const SizedBox(width:6),Text(showFilters?'بستن فیلترها':'فیلترها')])))])),
      if (!home && !widget.search&&showFilters) filterBar(),
      if (widget.search && !keyboard && (items.isNotEmpty || searchVariant.isNotEmpty || searchYear != 0)) searchFilterBar(),
      if (loading) const LinearProgressIndicator(),
      if (error != null) Padding(padding:const EdgeInsets.all(8),child:TvFocusTile(onPressed:()=>load(append: widget.search && items.isNotEmpty && canLoadMore),child:const Padding(padding:EdgeInsets.all(10),child:Row(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.cloud_off_outlined),SizedBox(width:8),Text('دریافت اطلاعات ناموفق بود — تلاش مجدد')])))),
      Expanded(child: widget.search && keyboard ? const Center(child: Icon(Icons.search, color: Color(0xFF424242), size: 60)) : home ? ListView(controller: scroll, children: [
        hero((box.maxHeight * .65).clamp(140.0, 680.0).toDouble()),
        continueRail(),
        if(homeItems.isNotEmpty)Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:6),child:Row(children:[
          const SizedBox(width:8),
          TvFocusTile(onPressed:()=>pickFilter('سال انتشار',{'0':'همه سال‌ها',for(final y in years)y.toString():y.toString()},releaseYear.toString(),(v)=>setState(()=>releaseYear=int.tryParse(v)??0)),child:Padding(padding:const EdgeInsets.all(8),child:Text(releaseYear==0?'همه سال‌ها':releaseYear.toString()))),
          if(releaseYear>0)TvFocusTile(onPressed:()=>setState((){releaseYear=0;}),child:const Padding(padding:EdgeInsets.all(8),child:Text('حذف فیلترها'))),
        ])),
        for (final section in homeSections) ...[
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8), child: Text(section.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          SizedBox(height: cardHeight, child: ListView.separated(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: section.items.where(FamilyMode.allows).length, separatorBuilder: (_, __) => const SizedBox(width: 12), itemBuilder: (_, i) => SizedBox(width: cardWidth, child: poster(section.items.where(FamilyMode.allows).elementAt(i), autofocus: featured.isEmpty && section == homeSections.first && i == 0)))),
          if (section == homeSections.first) const FilmcaseHomeAd(tv: true),
        ],
      ]) : GridView.builder(controller: scroll, padding: const EdgeInsets.all(16), gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: cardWidth / cardHeight), itemCount: visible.length, itemBuilder: (_, i) => poster(visible[i], autofocus: i == 0 && !widget.search,focusNode:i==0?firstResultFocus:null))),
      if (widget.search && keyboard) Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), child: keys()),
      if (!home && (!widget.search || !keyboard) && canLoadMore) TextButton(focusNode: resultFocus, onPressed: more ? null : () => load(append: true), child: const Text('نمایش بیشتر')),
      if (!loading && error==null && visible.isEmpty && (!widget.search || !keyboard) && (!home||sections.isEmpty)) const Padding(padding: EdgeInsets.all(12), child: Text('عنوانی یافت نشد')),
    ]);
  });
}
