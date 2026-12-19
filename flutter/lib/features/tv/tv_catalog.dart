import 'package:shared_preferences/shared_preferences.dart';
import '../history/watch_history.dart';
import '../../core/ui/filmcase_poster.dart';
import '../../core/ui/filmcase_ui.dart';
import '../../core/ui/persian_date.dart';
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
import '../../core/family/family_mode.dart';
import '../../core/theme/app_theme.dart';

class TvDevice {
  static bool active = false;
  static Future<void> init() async {
    try { active = await const MethodChannel('filmcase/device').invokeMethod<bool>('isTv') ?? false; } catch (_) {}
  }
}

class TvShell extends StatelessWidget {
  const TvShell({super.key, required this.location, required this.child, this.handleBack = true});
  final String location;
  final Widget child;
  final bool handleBack;
  @override
  Widget build(BuildContext context) {
    final kids = FamilyMode.enabled.value;
    final compact = MediaQuery.sizeOf(context).height < 500;
    return PopScope(
      canPop: !handleBack || location == '/home',
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && handleBack && location != '/home') context.go('/home');
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(child: Row(children: [
          SizedBox(width: compact ? 70 : 88, child: LayoutBuilder(builder: (context, bounds) {
            final small = bounds.maxHeight < 500;
            return Column(children: [
              SizedBox(height: small ? 8 : 20),
              Image.asset('assets/images/filmcase_logo.png', width: small ? 34 : 46, height: small ? 34 : 46),
              SizedBox(height: small ? 6 : 22),
              _nav(context, '/home', Icons.home_rounded, 'خانه'),
              _nav(context, '/movies', Icons.movie_rounded, 'فیلم‌ها'),
              _nav(context, '/series', Icons.tv_rounded, 'سریال‌ها'),
              _nav(context, '/search', Icons.search_rounded, 'جستجو'),
              if (!kids) _nav(context, '/watchlist', Icons.favorite_rounded, 'علاقه‌مندی'),
              if (!kids) _nav(context, '/imdb', Icons.local_movies_rounded, 'دنیای سینما'),
              const Spacer(),
              _nav(context, '/family', Icons.family_restroom_rounded, 'حالت کودک'),
              if (!kids) _nav(context, '/profile', Icons.person_rounded, 'پروفایل'),
              SizedBox(height: small ? 4 : 10),
            ]);
          })),
          Expanded(child: child),
        ])),
      ),
    );
  }

  Widget _nav(BuildContext context, String path, IconData icon, String label) {
    final small = MediaQuery.sizeOf(context).height < 500;
    final selected = location == path;
    final color = selected ? AppColors.primary : Colors.white70;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: small ? 3 : 6, vertical: small ? 2 : 4),
      child: TvFocusTile(
        selected: selected,
        onPressed: () => context.go(path),
        child: SizedBox(
          height: small ? 38 : 54,
          width: double.infinity,
          child: Tooltip(
            message: label,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: small ? 21 : 25, color: color),
              const SizedBox(height: 2),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(fontSize: small ? 9 : 10, fontWeight: selected ? FontWeight.w800 : FontWeight.w500, color: color)),
            ]),
          ),
        ),
      ),
    );
  }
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
      decoration: BoxDecoration(color: focused ? const Color(0xFF363118) : widget.selected ? const Color(0xFF2A2716) : widget.fill, borderRadius: BorderRadius.circular(12), border: Border.all(color: focused ? AppColors.primary : Colors.transparent, width: 4)),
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
  void initState() { super.initState(); query = widget.initialQuery; if (!widget.search || query.trim().length >= 2) { keyboard = false; load(); } if (!home) loadGenres(); }
  @override
  void dispose() { scroll.dispose(); resultFocus.dispose(); firstResultFocus.dispose(); queryFocus.dispose(); super.dispose(); }
  Future<void> load({bool append = false}) async {
    if (append && (loading || more || next == null)) return;
    final gen = ++generation;
    setState(() { loading = !append; more = append; error = null; if (!append) { next = null; items = []; } });
    try {
      final api = sl<ApiClient>();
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
      if (widget.search && !keyboard && !append) WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) {if(visible.isNotEmpty) firstResultFocus.requestFocus(); else queryFocus.requestFocus();} });
    } catch (_) {
      if (mounted && gen == generation) setState(() { loading = false; more = false; error = 'دریافت اطلاعات ناموفق بود'; });
    }
  }
  Future<void> open(MediaTitle t, {bool play = false}) async {
    if(t.slug==null||!FamilyMode.allows(t))return;
    final previous=FocusManager.instance.primaryFocus;
    final location=Uri(pathSegments:['','detail',t.slug!],queryParameters:play?{'play':'1'}:const {}).toString();
    await context.push(location);
    if(!mounted||!FamilyMode.allows(t))return;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(mounted&&previous?.context!=null&&previous!.canRequestFocus)previous.requestFocus();
    });
  }
  Widget continueRail(){
    if(FamilyMode.enabled.value)return const SizedBox.shrink();
    return ValueListenableBuilder<int>(valueListenable:WatchHistory.revision,builder:(context,_,__){
      final entries=WatchHistory.read(sl<SharedPreferences>()).where((e)=>e['completed']!=true&&e['slug'] is String&&(e['slug'] as String).isNotEmpty).take(10).toList();
      if(entries.isEmpty)return const SizedBox.shrink();
      return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Padding(padding:EdgeInsets.symmetric(horizontal:20,vertical:8),child:Text('ادامه تماشا',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold))),
        SizedBox(height:120,child:ListView.separated(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:16),itemCount:entries.length,separatorBuilder:(_,__)=>const SizedBox(width:12),itemBuilder:(context,i){
          final entry=entries[i];
          return SizedBox(width:216,child:TvFocusTile(onPressed:(){
            if(FamilyMode.enabled.value)return;
            context.push(Uri(pathSegments:['','detail',entry['slug'] as String],queryParameters:{'resume':entry['key'].toString()}).toString());
          },child:Column(children:[
            Expanded(child:Stack(fit:StackFit.expand,children:[
              CachedNetworkImage(imageUrl:entry['poster']?.toString()??'',memCacheWidth:360,fit:BoxFit.cover,errorWidget:(_,__,___)=>const ColoredBox(color:Color(0xFF252525))),
              const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Colors.transparent,Colors.black87]))),
              const Center(child:Icon(Icons.play_circle_outline,size:32)),
              Positioned(bottom:0,left:0,right:0,child:LinearProgressIndicator(value:WatchHistory.progress(entry),minHeight:4)),
            ])),
            Padding(padding:const EdgeInsets.all(4),child:Text(entry['title']?.toString()??'',maxLines:1,overflow:TextOverflow.ellipsis)),
          ])));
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
  Widget poster(MediaTitle t, {bool autofocus = false, FocusNode? focusNode}) => TvFocusTile(
    key: ValueKey(t.slug ?? t.id ?? t.displayTitle),
    focusNode: focusNode,
    enlarge: true,
    autofocus: autofocus,
    onMenu: () => quickMenu(t),
    onPressed: () => open(t),
    onFocus: (focused) { if (focused && mounted && selected != t && home) setState(() => selected = t); },
    child: Padding(padding: const EdgeInsets.all(4), child: FilmcasePosterCard(title: t, compact: true)),
  );
  bool homeMatches(MediaTitle t)=>FamilyMode.allows(t)&&(releaseYear==0||t.year==releaseYear);
  Widget hero(double height, {bool autofocus = false}) {
    final safe = featured.where(FamilyMode.allows).toList();
    final t = safe.isEmpty ? null : safe[featuredIndex % safe.length];
    if (t == null) return const SizedBox.shrink();
    final year = persianYearLabel(t.year);
    final meta = [
      if (t.rating != null) '★ ${t.rating!.toStringAsFixed(1)}',
      if (year.isNotEmpty) year,
      t.type == 'series' ? 'سریال' : 'فیلم',
      ...t.genres.take(2).map((g) => g.name),
    ].join('  •  ');
    return SizedBox(
      height: height,
      child: Stack(fit: StackFit.expand, children: [
        CachedNetworkImage(
          imageUrl: (t.backdropUrl?.isNotEmpty == true ? t.backdropUrl : t.posterUrl) ?? '',
          memCacheWidth: 1200,
          maxWidthDiskCache: 1920,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          errorWidget: (_, __, ___) => const ColoredBox(color: AppColors.surface),
        ),
        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft, colors: [Color(0xF2181818), Color(0xCC181818), Color(0x33181818)]))),
        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x66000000), Colors.transparent, Color(0xFF181818)], stops: [0, .5, 1]))),
        Align(
          alignment: Alignment.centerRight,
          child: FractionallySizedBox(
            widthFactor: .56,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 28, 20),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(border: Border.all(color: AppColors.primary), borderRadius: BorderRadius.circular(7), color: const Color(0x66000000)),
                  child: Text(t.type == 'series' ? 'سریال ویژه' : 'فیلم ویژه', style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 10),
                Text(t.displayTitle, style: TextStyle(fontSize: height < 230 ? 22 : 31, fontWeight: FontWeight.w900, height: 1.25), maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 8),
                Text(meta, style: const TextStyle(color: AppColors.primary, fontSize: 13.5, fontWeight: FontWeight.w700), maxLines: 2, overflow: TextOverflow.ellipsis),
                if (height >= 230) ...[
                  const SizedBox(height: 8),
                  Flexible(child: Text(t.overview ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFDDDDDD), fontSize: 13.5, height: 1.7))),
                ],
                const SizedBox(height: 14),
                Wrap(spacing: 12, runSpacing: 8, children: [
                  TvFocusTile(
                    autofocus: autofocus,
                    onPressed: () => open(t, play: true),
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.play_arrow_rounded, color: AppColors.onPrimary, size: 24),
                        SizedBox(width: 8),
                        Text('مشاهده و دانلود', style: TextStyle(color: AppColors.onPrimary, fontWeight: FontWeight.w800, fontSize: 15)),
                      ]),
                    ),
                  ),
                  TvFocusTile(
                    onPressed: () => open(t),
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      decoration: BoxDecoration(color: const Color(0xAA161616), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white24)),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.info_outline, size: 20),
                        SizedBox(width: 8),
                        Text('جزئیات بیشتر', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      ]),
                    ),
                  ),
                ]),
              ]),
            ),
          ),
        ),
        if (safe.length > 1)
          Positioned(
            left: 16,
            bottom: 12,
            child: Row(children: [
              TvFocusTile(onPressed: () => setState(() => featuredIndex = (featuredIndex - 1 + safe.length) % safe.length), child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.chevron_right))),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Text('${toPersianDigits(featuredIndex % safe.length + 1)} / ${toPersianDigits(safe.length)}')),
              TvFocusTile(onPressed: () => setState(() => featuredIndex = (featuredIndex + 1) % safe.length), child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.chevron_left))),
            ]),
          ),
      ]),
    );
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

  List<MediaTitle> get visible => items.where((t) => FamilyMode.allows(t) && (minRating == 0 || (t.rating ?? 0) >= minRating) && (country.isEmpty||t.countries.contains(country)) && (variant.isEmpty||t.hasVariant(variant)) && (age.isEmpty || (t.ageRating ?? '').trim().toUpperCase() == age)).toList();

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

  void submitSearch() {
    if (query.trim().length < 2) return;
    setState(() => keyboard = false);
    load();
  }

  Widget keys() {
    final letters = numeric ? ['1234567890','@#&()-_+','!?:/'] : latin ? ['qwertyuiop','asdfghjkl','zxcvbnm'] : ['ابپتثجچحخد','ذرزژسشصضطظ','عغفقکگلمنوهی'];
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
    final cardHeight = cardWidth * 1.5 + 64;
    final homeItems=items.where(FamilyMode.allows).toList();
    final genreSections=homeGenreSections(homeItems.where(homeMatches));
    final years=homeItems.map((t)=>t.year).whereType<int>().toSet().toList()..sort((a,b)=>b.compareTo(a));
    final updated=recentlyUpdatedTitles(homeItems.where(homeMatches));
    final homeSections=[if(updated.isNotEmpty)HomeSection(title:'آخرین بروزرسانی‌ها',items:updated),...sections.map((s)=>HomeSection(title:s.title,items:catalogueUpdatedFirst(s.items.where(homeMatches)))).where((s)=>s.items.isNotEmpty),...genreSections.where((g)=>!sections.any((s)=>s.title.trim()==g.title))];
    return Column(children: [
      if (widget.search) Padding(padding: const EdgeInsets.all(14), child: Row(children: [
        Expanded(child: OutlinedButton.icon(focusNode: queryFocus, onPressed: () => setState(() => keyboard = !keyboard), icon: const Icon(Icons.search), label: Text(query.isEmpty ? 'جستجو...' : query, maxLines: 1, overflow: TextOverflow.ellipsis))),
        IconButton(tooltip: 'پاک کردن جستجو', onPressed: () { ++generation; setState(() { query = ''; items = []; next = null; loading = false; more = false; error = null; keyboard = true; }); }, icon: const Icon(Icons.clear)),
      ])),
      if(!home&&!widget.search)Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:4),child:Row(children:[Expanded(child:Text(widget.type=='series'?'آرشیو سریال‌ها':'آرشیو فیلم‌ها',style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18))),TvFocusTile(selected:showFilters,onPressed:()=>setState(()=>showFilters=!showFilters),child:Padding(padding:const EdgeInsets.all(8),child:Row(children:[const Icon(Icons.tune,size:18),const SizedBox(width:6),Text(showFilters?'بستن فیلترها':'فیلترها')])))])),
      if (!home && !widget.search&&showFilters) filterBar(),
      if (loading) const LinearProgressIndicator(),
      if (error != null) Padding(padding:const EdgeInsets.all(8),child:TvFocusTile(onPressed:()=>load(),child:const Padding(padding:EdgeInsets.all(10),child:Row(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.cloud_off_outlined),SizedBox(width:8),Text('دریافت اطلاعات ناموفق بود — تلاش مجدد')])))),
      Expanded(child: widget.search && keyboard ? const Center(child: Icon(Icons.search, color: Color(0xFF424242), size: 60)) : home ? ListView(controller: scroll, children: [
        hero((box.maxHeight * .46).clamp(190.0, 480.0).toDouble(), autofocus: featured.isNotEmpty),
        if(homeItems.isNotEmpty)Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:6),child:Row(children:[
          const SizedBox(width:8),
          TvFocusTile(onPressed:()=>pickFilter('سال انتشار',{'0':'همه سال‌ها',for(final y in years)y.toString():toPersianDigits(persianYearLabel(y))},releaseYear.toString(),(v)=>setState(()=>releaseYear=int.tryParse(v)??0)),child:Padding(padding:const EdgeInsets.all(8),child:Text(releaseYear==0?'همه سال‌ها':toPersianDigits(persianYearLabel(releaseYear))))),
          if(releaseYear>0)TvFocusTile(onPressed:()=>setState((){releaseYear=0;}),child:const Padding(padding:EdgeInsets.all(8),child:Text('حذف فیلترها'))),
        ])),
        continueRail(),
        for (final section in homeSections) ...[
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8), child: Text(section.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          SizedBox(height: cardHeight, child: ListView.separated(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: section.items.where(FamilyMode.allows).length, separatorBuilder: (_, __) => const SizedBox(width: 12), itemBuilder: (_, i) => SizedBox(width: cardWidth, child: poster(section.items.where(FamilyMode.allows).elementAt(i), autofocus: featured.isEmpty && section == homeSections.first && i == 0)))),
          if (section == homeSections.first) const FilmcaseHomeAd(tv: true),
        ],
      ]) : GridView.builder(controller: scroll, padding: const EdgeInsets.all(16), gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: cardWidth / cardHeight), itemCount: visible.length, itemBuilder: (_, i) => poster(visible[i], autofocus: i == 0 && !widget.search,focusNode:i==0?firstResultFocus:null))),
      if (widget.search && keyboard) Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), child: keys()),
      if (!home && (!widget.search || !keyboard) && next != null) TextButton(focusNode: resultFocus, onPressed: more ? null : () => load(append: true), child: const Text('نمایش بیشتر')),
      if (!loading && error==null && visible.isEmpty && (!widget.search || !keyboard) && (!home||sections.isEmpty)) const Padding(padding: EdgeInsets.all(12), child: Text('عنوانی یافت نشد')),
    ]);
  });
}
