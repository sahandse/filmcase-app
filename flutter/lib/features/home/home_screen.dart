import '../../core/ui/cinema_skeleton.dart';
import '../../core/ui/poster_badges.dart';
import '../../core/ui/filmcase_ui.dart';
import 'dart:convert';
import 'dart:async';
import '../genres/genre_catalogue.dart';
import '../genres/genre_archive_screen.dart';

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
  List<Genre> _siteGenres=[];
  bool _genreError=false;
  int _genreGeneration=0;
  Future<void> _loadSiteGenres()async{
    final gen=++_genreGeneration;
    try{final genres=await GenreCatalogue(_api).genres();if(mounted&&gen==_genreGeneration)setState((){_siteGenres=genres;_genreError=false;});}catch(_){if(mounted&&gen==_genreGeneration)setState(()=>_genreError=true);}
  }
  String? _error;
  bool _loading = true;
  String _variant = '';
  int _year=0;
  bool _matches(MediaTitle t) {
    if (!FamilyMode.allows(t)) return false;
    if(_year>0&&t.year!=_year)return false;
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
      return const Scaffold(body:CinemaSkeleton());
    }
    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('دریافت اطلاعات ناموفق بود',textAlign:TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _load, child: const Text('تلاش مجدد')),
            ],
          ),
        ),
      );
    }
    final feed = _feed;
    final available=[...(feed?.banners??const <MediaTitle>[]),...((feed?.sections??const <HomeSection>[]).expand((s)=>s.items))].where(FamilyMode.allows).toList();
    final genreSections=_siteGenres;
    final years=available.map((t)=>t.year).whereType<int>().toSet().toList()..sort((a,b)=>b.compareTo(a));
    final updated=recentlyUpdatedTitles(available.where(_matches));
    final banners = (feed?.banners ?? const <MediaTitle>[]).where(FamilyMode.allows).where((t)=>t.slug!=null&&t.posterUrl?.isNotEmpty==true).toList();
    final sections = (feed?.sections ?? const <HomeSection>[]).map((s) => HomeSection(title: s.title, type: s.type, items: catalogueUpdatedFirst(s.items.where(_matches)))).where((s) => s.items.isNotEmpty).toList();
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
              expandedHeight: banners.isEmpty ? 56 : (MediaQuery.sizeOf(context).height * .62).clamp(360.0, 560.0).toDouble(),
              title: Row(children: [
                Image.asset('assets/images/filmcase_logo.png', width: 30, height: 30),
                const SizedBox(width: 8),
                const Text('فیلم کیس', style: TextStyle(fontWeight: FontWeight.w800,fontSize:21)),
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
            SliverToBoxAdapter(child: SizedBox(height:58,child:ListView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:16),children:[
              for(final entry in const {'':'همه آثار','dub':'دوبله فارسی','sub':'زیرنویس فارسی'}.entries)
                Padding(padding:const EdgeInsetsDirectional.only(end:8),child:ChoiceChip(label:Text(entry.value),selected:_variant==entry.key,onSelected:(_)=>setState(()=>_variant=entry.key))),
            ]))),
            if(years.isNotEmpty)SliverToBoxAdapter(child:Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:6),child:Row(children:[
              const Icon(Icons.calendar_today_outlined,size:18,color:AppColors.primary),const SizedBox(width:8),
              const Text('سال انتشار'),const Spacer(),
              DropdownButton<int>(value:years.contains(_year)?_year:0,items:[const DropdownMenuItem(value:0,child:Text('همه سال‌ها')),for(final y in years)DropdownMenuItem(value:y,child:Text(y.toString()))],onChanged:(v)=>setState(()=>_year=v??0)),
              if(_year>0||_variant.isNotEmpty)IconButton(tooltip:'پاک کردن فیلترها',onPressed:()=>setState((){_year=0;_variant='';}),icon:const Icon(Icons.clear)),
            ]))),
            if (!FamilyMode.enabled.value) SliverToBoxAdapter(child: const _ContinueWatching()),
            if(updated.isNotEmpty)SliverToBoxAdapter(child:_Section(title:'آخرین بروزرسانی‌ها',items:updated)),
            for (final section in sections) ...[
              SliverToBoxAdapter(child: _Section(title: section.title, items: section.items)),
              if (section == sections.first) const SliverToBoxAdapter(child: FilmcaseHomeAd()),
            ],
            for(final genre in genreSections)
              SliverToBoxAdapter(child:_SiteGenreRail(key:ValueKey(GenreCatalogue.key(genre)+':'+_genreGeneration.toString()),genre:genre,year:_year,variant:_variant)),
            if(_genreError)SliverToBoxAdapter(child:TextButton.icon(onPressed:_loadSiteGenres,icon:const Icon(Icons.refresh),label:const Text('دریافت دوباره ژانرهای سایت'))),
            if (top.length >= 3)
              SliverToBoxAdapter(child: _Section(title: 'برترین عناوین این صفحه', items: top.take(10).toList(), ranked: true)),
            if (!FamilyMode.enabled.value) SliverToBoxAdapter(child: _CinemaHub()),
            if (sections.isEmpty&&genreSections.isEmpty&&updated.isEmpty)
              const SliverToBoxAdapter(child: Padding(
                padding: EdgeInsets.all(32),
                child: FilmcaseEmpty(icon:Icons.movie_outlined,title:'عنوانی در دسترس نیست'),
              )),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }
}

class _SiteGenreRail extends StatefulWidget{
 const _SiteGenreRail({super.key,required this.genre,required this.year,required this.variant});
 final Genre genre;
 final int year;
 final String variant;
 @override
 State<_SiteGenreRail> createState()=>_SiteGenreRailState();
}
class _SiteGenreRailState extends State<_SiteGenreRail>{
 List<MediaTitle> items=[];
 bool loading=true,failed=false;
 @override
 void initState(){super.initState();load();}
 Future<void> load()async{
  try{
   final page=await GenreCatalogue(sl<ApiClient>()).page(widget.genre);
   final unique=<String,MediaTitle>{};
   for(final t in page.items){final id=t.slug??t.id?.toString();if(id!=null&&GenreCatalogue.matches(t,widget.genre))unique[id]=t;}
   if(mounted)setState((){items=catalogueUpdatedFirst(unique.values);loading=false;failed=false;});
  }catch(_){if(mounted)setState((){loading=false;failed=true;});}
 }
 @override
 Widget build(BuildContext context){
  final visible=items.where((t)=>FamilyMode.allows(t)&&(widget.year==0||t.year==widget.year)&&(widget.variant.isEmpty||t.hasVariant(widget.variant))).toList();
  void open()=>Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>GenreArchiveScreen(genre:widget.genre,year:widget.year,variant:widget.variant)));
  return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   Padding(padding:const EdgeInsets.fromLTRB(16,12,16,0),child:Row(children:[Expanded(child:Text(widget.genre.name,style:const TextStyle(fontSize:17,fontWeight:FontWeight.w800))),TextButton(onPressed:open,child:const Text('مشاهده همه'))])),
   if(loading)const LinearProgressIndicator()
   else if(failed)TextButton(onPressed:load,child:const Text('تلاش مجدد'))
   else if(visible.isNotEmpty)_Section(title:'',items:visible)
   else const Padding(padding:EdgeInsets.all(12),child:Text('برای مشاهده آرشیو ژانر، مشاهده همه را بزنید')),
  ]);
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
  final _pages=PageController();
  Timer? _timer;
  @override
  void initState(){super.initState();_timer=Timer.periodic(const Duration(seconds:7),(_){if(!mounted||widget.items.length<2||!_pages.hasClients||MediaQuery.disableAnimationsOf(context)||ModalRoute.of(context)?.isCurrent!=true)return;_pages.animateToPage((_index+1)%widget.items.length,duration:const Duration(milliseconds:350),curve:Curves.easeInOut);});}
  @override
  void dispose(){_timer?.cancel();_pages.dispose();super.dispose();}
  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller:_pages,
          itemCount: items.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (context, i) {
            final t = items[i];
            // The wide backdrop fills the whole banner, like the web slider.
            final image = (t.backdropUrl?.isNotEmpty == true ? t.backdropUrl : t.posterUrl);
            final canOpen = t.slug != null && t.slug!.isNotEmpty && FamilyMode.allows(t);
            return Stack(
              fit: StackFit.expand,
              children: [
                CachedNetworkImage(imageUrl: image ?? '', memCacheWidth: 1200, maxWidthDiskCache: 1600, fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  placeholder: (_, __) => const ColoredBox(color: AppColors.surface),
                  errorWidget: (_, __, ___) => const ColoredBox(color: AppColors.surface)),
                const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Color(0x99121316), Colors.transparent, Color(0xE6121316), AppColors.background],
                  stops: [0, .3, .78, 1],
                ))),
                Positioned(left: 20, right: 20, bottom: 46, child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const DecoratedBox(decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.all(Radius.circular(999))), child: Padding(padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4), child: Text('پیشنهاد فیلم‌کیس', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black)))),
                      const SizedBox(width: 8),
                      if(t.rating != null) Text('★ ${t.rating}', style: const TextStyle(color: Color(0xFFFFC24B), fontWeight: FontWeight.bold)),
                    ]),
                    const SizedBox(height: 10),
                    Text(t.displayTitle, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 32, height: 1.15, fontWeight: FontWeight.w900, color: Colors.white)),
                    const SizedBox(height: 8),
                    Text([if(t.year != null) '${t.year}', if(t.type == 'series') 'سریال' else 'فیلم', ...t.genres.take(3).map((g) => g.name)].join(' • '),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                    const SizedBox(height: 16),
                    Row(children: [
                      Expanded(child: ElevatedButton.icon(
                        onPressed: canOpen ? () => context.push('/detail/${Uri.encodeComponent(t.slug!)}') : null,
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('تماشا'),
                      )),
                      const SizedBox(width: 10),
                      Expanded(child: OutlinedButton.icon(
                        onPressed: canOpen ? () => context.push('/detail/${Uri.encodeComponent(t.slug!)}') : null,
                        icon: const Icon(Icons.info_outline),
                        label: const Text('جزئیات'),
                      )),
                    ]),
                  ],
                )),
              ],
            );
          },
        ),
        Positioned(bottom: 14, left: 0, right: 0, child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(items.length, (i) => AnimatedContainer(
            duration: FilmcaseLayout.motion(context,milliseconds:200),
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
        if(title.isNotEmpty)Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
          child: Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ),
        SizedBox(
          height: 224,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final t = items[i];
              return InkWell(
                borderRadius:BorderRadius.circular(FilmcaseDesign.artworkRadius),
                onTap: () {
                  if (t.slug != null && t.slug!.isNotEmpty) {
                    context.push('/detail/${Uri.encodeComponent(t.slug!)}');
                  }
                },
                child: SizedBox(
                  width: ranked?174:136,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Stack(fit:StackFit.expand,children:[
                          if(ranked) Align(alignment:Alignment.bottomRight,child:Text((i+1).toString(),style:const TextStyle(fontSize:96,height:1,fontWeight:FontWeight.w900,color:Color(0xFF555555)))),
                          Padding(padding:EdgeInsets.only(right:ranked?38:0),child:ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Stack(fit:StackFit.expand,children:[
                          CachedNetworkImage(imageUrl: t.posterUrl ?? '',memCacheWidth:420,maxWidthDiskCache:720,fit:BoxFit.cover,errorWidget:(_,__,___)=>Container(color:AppColors.surface)),
                          PosterBadges(title:t),
                        ]),
                        )),
                        ]),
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
        SizedBox(height: 186, child: ListView.separated(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: entries.length, separatorBuilder: (_, __) => const SizedBox(width: 10), itemBuilder: (context, i) {
          final e = entries[i];
          return InkWell(onTap: () { final slug = e['slug']?.toString() ?? ''; if (slug.isNotEmpty&&!FamilyMode.enabled.value) context.push('/detail/${Uri.encodeComponent(slug)}?resume=${Uri.encodeQueryComponent(e['key'].toString())}'); },
            child: SizedBox(width: 208, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Stack(fit: StackFit.expand, children: [
                ClipRRect(borderRadius: BorderRadius.circular(16), child: CachedNetworkImage(imageUrl: e['poster']?.toString() ?? '', memCacheWidth: 420, maxWidthDiskCache: 720, fit: BoxFit.cover, errorWidget: (_, __, ___) => const ColoredBox(color: AppColors.surface))),
                const Center(child: Icon(Icons.play_circle_fill, color: AppColors.primary, size: 48)),
                Positioned(top:4,left:4,child:IconButton(tooltip:'حذف از ادامه تماشا',onPressed:()=>WatchHistory.remove(sl<SharedPreferences>(),e['key'].toString()),icon:const Icon(Icons.cancel,color:Colors.white))),
              ])),
              LinearProgressIndicator(value: WatchHistory.progress(e)),
              const SizedBox(height: 6),
              Text(e['title']?.toString() ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
              Text((( ((e['duration'] as num?) ?? 0) - ((e['position'] as num?) ?? 0) ) / 60000).ceil().clamp(0,9999).toString() + ' دقیقه مانده', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
            ])));
        })),
      ]);
    },
  );
}

class _CinemaHub extends StatelessWidget {
  @override
  Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.fromLTRB(16,12,16,24),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Row(children:[Text('دنیای سینما',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800)),SizedBox(width:8),DecoratedBox(decoration:BoxDecoration(color:Color(0xFFF5C518),borderRadius:BorderRadius.all(Radius.circular(5))),child:Padding(padding:EdgeInsets.symmetric(horizontal:6,vertical:2),child:Text('IMDb',style:TextStyle(color:Colors.black,fontWeight:FontWeight.bold))))]),
    const SizedBox(height:12),
    Row(children:[
      for(int i=0;i<3;i++) Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:InkWell(borderRadius:BorderRadius.circular(16),onTap:()=>context.push('/imdb?tab='+i.toString()),child:Container(height:108,padding:const EdgeInsets.all(10),decoration:BoxDecoration(borderRadius:BorderRadius.circular(16),color:const [Color(0xFF29240E),Color(0xFF112B35),Color(0xFF33200F)][i],border:Border.all(color:const [Color(0xFF756521),Color(0xFF24617A),Color(0xFF78451B)][i])),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(const [Icons.emoji_events,Icons.calendar_month,Icons.newspaper][i],color:const [Color(0xFFF5C518),Colors.lightBlue,AppColors.primary][i],size:28),const SizedBox(height:8),Text(const ['باکس آفیس','تاریخ انتشار','اخبار سینما'][i],textAlign:TextAlign.center,maxLines:2,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:12))]))))),
    ]),
  ]));
}
