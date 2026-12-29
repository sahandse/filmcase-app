import '../../core/ui/filmcase_ui.dart';
import '../../core/ui/persian_date.dart';
import '../history/watch_history.dart';
import 'dart:async';
import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';

import '../../core/api/api_constants.dart';
import '../../core/family/family_mode.dart';
import '../../core/models/filmcase_models.dart';
import '../../core/models/title_comment.dart';
import '../../core/theme/app_theme.dart';
import '../downloads/download_repository.dart';
import '../downloads/tondro_launcher.dart';
import '../settings/release_links.dart';
import '../tv/tv_catalog.dart';
import '../watchlist/data/datasources/watchlist_remote_datasource.dart';
import 'presentation/pages/detail/controller/cubit/detail_cubit.dart';

class DetailView extends StatefulWidget {
  const DetailView({super.key, this.slug,this.resumeKey,this.openPlayback=false});
  final bool openPlayback;
  final String? resumeKey;
  final String? slug;
  @override
  State<DetailView> createState() => _DetailViewState();
}

class _DetailViewState extends State<DetailView> {
  // api/downloads/watchlist are provided by DetailCubit.
  MediaTitle? _title;
  Map<String, dynamic> _metadata = {};
  bool _expandedOverview = false;
  int _seasonIndex = 0;
  int _section = 0;
  String _episodeVariant = '';
  bool _batchBusy=false;
  final _tvScroll=ScrollController();
  bool _tvRelatedFocused=false;
  final _episodesAnchor=GlobalKey();
  bool _saved = false;
  bool _resumeHandled=false;
  bool _loading = true;
  String? _error;
  final _commentName = TextEditingController();
  final _commentBody = TextEditingController();
  int? _commentRating;
  bool _commentBusy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cubit = context.read<DetailCubit>();
    await cubit.load(widget.slug ?? '');
    if (!mounted) return;
    final s = cubit.state;
    setState(() {
      _title = s.title;
      _metadata = s.metadata;
      _loading = s.loading;
      _error = s.error;
      _saved = s.saved;
      _seasonIndex = s.seasonIndex;
    });
    final t = _title;
    if(!_resumeHandled&&widget.openPlayback&&t!=null&&FamilyMode.allows(t)){
      _resumeHandled=true;
      final loaded=t;
      WidgetsBinding.instance.addPostFrameCallback((_) {if(!mounted||!FamilyMode.allows(loaded))return;if(loaded.seasons.isNotEmpty){if(TvDevice.active){_tvEpisodes(loaded);}else{_showEpisodes();}}else{_startPlay(loaded);}});
    }else if(!_resumeHandled&&widget.resumeKey!=null&&t!=null&&!FamilyMode.enabled.value){
      _resumeHandled=true;
      final loaded=t;
      WidgetsBinding.instance.addPostFrameCallback((_) {if(mounted)_resumeFromHistory(loaded);});
    }
  }

  dynamic _decode(String s) {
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

  Future<Map<String,dynamic>?> _pickStream(List<Map<String,dynamic>> streams,{required bool forDownload})async{
    if(forDownload&&(TvDevice.active||FamilyMode.enabled.value))return null;
    final valid=streams.where(forDownload?_downloadable:_tvPlayable).toList();
    if(valid.isEmpty)return null;
    final prefs=await SharedPreferences.getInstance();
    if(!mounted)return null;
    final preferred=prefs.getString('filmcase_default_quality')??'ask';
    final last=FamilyMode.enabled.value?null:prefs.getString(forDownload?'filmcase_last_download_quality':'filmcase_last_play_quality');
    if(!forDownload&&preferred!='ask'){
      final matching=valid.where((s){final label=mediaQualityLabel(s).toLowerCase();return label.contains(preferred)||(preferred=='2160'&&label.contains('4k'));}).toList();
      if(matching.length==1)return matching.first;
    }
    final groups=groupMediaSources(valid);
    Widget content(BuildContext ctx,{required bool tv}){
      final first=groups.values.first.first;
      return ListView(shrinkWrap:true,padding:const EdgeInsets.symmetric(horizontal:16,vertical:8),children:[
        if(!tv)Padding(padding:const EdgeInsets.only(bottom:12),child:Text(forDownload?'انتخاب کیفیت دانلود':'انتخاب نسخه و کیفیت پخش',style:Theme.of(ctx).textTheme.titleLarge)),
        for(final group in groups.entries)...[
          Padding(padding:const EdgeInsets.fromLTRB(4,12,4,8),child:Text(group.key,style:TextStyle(color:Theme.of(ctx).colorScheme.primary,fontWeight:FontWeight.w800))),
          for(final s in group.value)Padding(padding:const EdgeInsets.only(bottom:6),child:Builder(builder:(context){
            final size=mediaSizeLabel(s);
            final remembered=last!=null&&last==mediaSelectionKey(s);
            final tile=ListTile(
              leading:Icon(isHlsMedia(s)?Icons.wifi_tethering:forDownload?Icons.download_outlined:Icons.play_circle_outline),
              title:Text(mediaQualityLabel(s),style:const TextStyle(fontWeight:FontWeight.w700)),
              subtitle:Text([if(isHlsMedia(s))'فقط پخش آنلاین',if(size.isNotEmpty&&!isHlsMedia(s))size,if(remembered)'انتخاب قبلی'].join(' • ')),
              trailing:Icon(remembered?Icons.check_circle_outline:Icons.chevron_left),
              onTap:tv?null:()=>Navigator.pop(ctx,s),
            );
            return tv?TvFocusTile(autofocus:identical(s,first),onPressed:()=>Navigator.pop(ctx,s),child:tile):Card(child:tile);
          })),
        ],
      ]);
    }
    final selected=TvDevice.active
      ?await showDialog<Map<String,dynamic>>(context:context,builder:(ctx)=>AlertDialog(title:const Text('انتخاب نسخه و کیفیت پخش'),content:SizedBox(width:560,height:(MediaQuery.sizeOf(ctx).height*.64).clamp(160.0,440.0).toDouble(),child:content(ctx,tv:true)),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('انصراف'))]))
      :await showModalBottomSheet<Map<String,dynamic>>(context:context,isScrollControlled:true,showDragHandle:true,builder:(ctx)=>SafeArea(child:ConstrainedBox(constraints:BoxConstraints(maxHeight:MediaQuery.sizeOf(ctx).height*.76),child:content(ctx,tv:false))));
    if(selected!=null&&!FamilyMode.enabled.value)await prefs.setString(forDownload?'filmcase_last_download_quality':'filmcase_last_play_quality',mediaSelectionKey(selected));
    return selected;
  }

  Future<void> _resumeFromHistory(MediaTitle t) async {
    if(!mounted||FamilyMode.enabled.value||!FamilyMode.allows(t))return;
    final slug=t.slug??widget.slug??'';
    final key=widget.resumeKey;
    if(key==slug){await _startPlay(t);return;}
    for(final season in t.seasons){
      for(final episode in season.episodes){
        final id='${season.id}:${season.number}:${episode.id}:${episode.number}';
        if(key=='$slug:$id'&&episode.streams.any(_tvPlayable)){
          await _startPlay(t,streams:episode.streams,episodeKey:id,episodeLabel:'${season.displayName} - ${episode.displayLabel}');
          return;
        }
      }
    }
  }

  Future<void> _playFollowing(MediaTitle t,String currentKey) async {
    if(!mounted||!FamilyMode.allows(t))return;
    final ordered=<({MediaSeason season,MediaEpisode episode,String key})>[];
    for(final season in t.seasons){
      for(final episode in season.episodes){
        ordered.add((season:season,episode:episode,key:'${season.id}:${season.number}:${episode.id}:${episode.number}'));
      }
    }
    final index=ordered.indexWhere((e)=>e.key==currentKey);
    if(index<0||index+1>=ordered.length)return;
    final next=ordered[index+1];
    if(!next.episode.streams.any(_tvPlayable)){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('قسمت بعدی هنوز برای پخش در دسترس نیست')));
      return;
    }
    await _startPlay(t,streams:next.episode.streams,episodeKey:next.key,episodeLabel:'${next.season.displayName} - ${next.episode.displayLabel}');
  }

  bool _hasFollowing(MediaTitle t,String? key){
    if(key==null)return false;
    final ordered=[for(final season in t.seasons)for(final ep in season.episodes)(key:'${season.id}:${season.number}:${ep.id}:${ep.number}',episode:ep)];
    final i=ordered.indexWhere((e)=>e.key==key);
    return i>=0&&i+1<ordered.length&&ordered[i+1].episode.streams.any(_tvPlayable);
  }

  Future<void> _startPlay(MediaTitle t, {List<Map<String, dynamic>>? streams, String? episodeKey, String? episodeLabel}) async {
    if (!FamilyMode.allows(t)) return;
    final sourceStreams = streams ?? t.streams;
    final hasAnyPlayable = sourceStreams.any(
      (s) => (s['url']?.toString() ?? '').isNotEmpty && s['playable'] != false && s['access_mode'] != 'paid',
    );
    if (!hasAnyPlayable) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لینک پخشی موجود نیست')),
      );
      return;
    }
    final stream = await _pickStream(sourceStreams, forDownload: false);
    if (stream == null || !mounted || !FamilyMode.allows(t)) return;
    final url = stream['url'].toString();
    final alternatives = sourceStreams.where((s) => (s['url']?.toString() ?? '').isNotEmpty && s['playable'] != false && s['access_mode'] != 'paid').toList();
    for (final item in alternatives) { FamilyMode.approve(item['url'].toString(), t); }
    final slug = t.slug ?? widget.slug ?? '';
    final key = episodeKey == null ? slug : '$slug:$episodeKey';
    final nextAvailable=_hasFollowing(t,episodeKey);
    final result=await context.push<String>(Uri(path: '/player', queryParameters: {'url': url, 'title': episodeLabel == null ? t.displayTitle : '${t.displayTitle} - $episodeLabel', 'slug': slug, 'mediaKey': key, if (t.posterUrl != null) 'poster': t.posterUrl!}).toString(), extra: {'sources':alternatives,'next_available':nextAvailable});
    if(mounted&&result=='next_episode'&&nextAvailable&&episodeKey!=null){await _playFollowing(t,episodeKey);}
    else if(mounted)setState((){});
  }

  Future<void> _startDownload(
    MediaTitle t, {
    List<Map<String, dynamic>>? streams,
    String? episodeLabel,
  }) async {
    if (FamilyMode.enabled.value || TvDevice.active) return;
    final sourceStreams = streams ?? t.streams;
    final hasAnyDownloadable = sourceStreams.any(_downloadable);
    if (!hasAnyDownloadable) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لینک دانلودی موجود نیست')),
      );
      return;
    }
    final stream = await _pickStream(sourceStreams, forDownload: true);
    if (stream == null || !mounted || FamilyMode.enabled.value || TvDevice.active) return;
    await _downloadMain(t, stream, episodeLabel: episodeLabel);
  }

  /// Shows the main download options: Tondro (opens the movie file link in
  /// the Tondro app when installed) or the in-app downloader.
  Future<void> _downloadMain(
    MediaTitle t,
    Map<String, dynamic> stream, {
    String? episodeLabel,
  }) async {
    if (FamilyMode.enabled.value || TvDevice.active) return;
    final url = stream['url'].toString();
    final qualityLabel = mediaQualityLabel(stream);
    final sizeLabel = mediaSizeLabel(stream);
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('دانلود اصلی', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text([qualityLabel, if (sizeLabel.isNotEmpty) sizeLabel].join(' • '), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              const SizedBox(height: 14),
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  leading: Image.asset('assets/images/tondro_icon.png', width: 42, height: 42),
                  title: const Text('دانلود با تندرو', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('باز کردن لینک در تندرو'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => Navigator.pop(ctx, 'tondro'),
                ),
              ),
              const SizedBox(height: 10),
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  leading: const Icon(Icons.download_for_offline_outlined, color: AppColors.primary, size: 32),
                  title: const Text('دانلود داخلی', style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('ذخیره در حافظه برنامه'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => Navigator.pop(ctx, 'internal'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'tondro') {
      final result = await openInTondro(url);
      if (result == TondroOpenResult.opened) return;
      if (!mounted) return;
      if (result == TondroOpenResult.failed) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('باز کردن لینک در تندرو ناموفق بود')));
        return;
      }
      final install = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('تندرو نصب نیست'),
          content: const Text('برای دانلود با تندرو، ابتدا برنامه تندرو را نصب کنید.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('نصب تندرو')),
          ],
        ),
      );
      if (install == true && mounted) await openReleaseLink(context, tondroInstallUrl);
      return;
    }
    if (choice != 'internal') return;
    final audioTag = stream['audio_tag']?.toString();
    final subtitleUrl = stream['subtitle_url']?.toString() ?? stream['subtitleUrl']?.toString();
    final prefs = await SharedPreferences.getInstance();
    final entry = await context.read<DetailCubit>().downloads.enqueueDownload(
      wifiOnly: prefs.getBool('filmcase_wifi_only') ?? false,
      title: episodeLabel != null ? '${t.displayTitle} - $episodeLabel' : t.displayTitle,
      subtitle: t.year?.toString(),
      posterUrl: t.posterUrl,
      qualityLabel: qualityLabel,
      audioTag: audioTag,
      sourceUrl: url,
      subtitleUrl: subtitleUrl,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(entry != null ? 'دانلود داخلی شروع شد' : 'دانلود ناموفق')),
    );
  }

  Future<void> _toggleSaved() async {
    if(FamilyMode.enabled.value)return;
    final key = widget.slug;
    if (key == null || key.isEmpty) return;
    await context.read<DetailCubit>().toggleSaved();
    if (!mounted) return;
    final saved = context.read<DetailCubit>().state.saved;
    setState(() => _saved = saved);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(saved ? 'به لیست تماشا اضافه شد' : 'از لیست تماشا حذف شد')));
  }

  bool _hasVariant(Map<String,dynamic> stream,String variant)=>mediaHasVariant(stream,variant);

  List<String> _names(dynamic raw) {
    if (raw is String) return raw.split(RegExp(r'[,،]')).map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    if (raw is List) return raw.map((v) => v is Map ? (v['name'] ?? v['title'] ?? '').toString() : v.toString()).where((s) => s.trim().isNotEmpty).toList();
    return [];
  }


  Map<String,List<CataloguePerson>> _creditRoles(){
    final roles=<String,List<CataloguePerson>>{};
    final raw=_metadata['credits'];
    if(raw is List){
      for(final item in raw.whereType<Map>()){
        final name=(item['name']??'').toString().trim();
        if(name.isEmpty||name.toUpperCase()=='N/A')continue;
        final role=(item['role']??'').toString().trim().toLowerCase();
        if(!const ['actor','director','writer','creator','producer'].contains(role))continue;
        final person=CataloguePerson(name,imageUrl:catalogueArtwork(item['profile_url']??item['image_url']??item['photo_url']));
        final list=roles.putIfAbsent(role,()=>[]);
        if(!list.any((p)=>p.name==name))list.add(person);
      }
    }
    return roles;
  }
  List<CataloguePerson> _castList(Map omdb){
    final credited=_creditRoles()['actor']??const [];
    if(credited.isNotEmpty)return credited;
    return CataloguePerson.parse(_metadata['cast']??_metadata['actors']??omdb['Actors']);
  }
  String _roleNames(dynamic raw,List<CataloguePerson>? people){
    final names=_names(raw);
    if(names.isNotEmpty)return names.join('، ');
    return people?.map((p)=>p.name).join('، ')??'';
  }
  List<String> _ratings(Map omdb){
    final found=<String>{};
    void add(String source,String value){
      final v=value.trim();
      if(v.isEmpty||v.toUpperCase()=='N/A')return;
      final label=switch(source.toLowerCase()){
        'internet movie database'||'imdb'=>'IMDb',
        'rotten tomatoes'=>'راتن تومیتوز',
        'metacritic'=>'متاکریتیک',
        _=>source.trim(),
      };
      found.add([if(label.isNotEmpty)label,v].join(' '));
    }
    final raw=_metadata['ratings'];
    if(raw is List){
      for(final item in raw.whereType<Map>()){add((item['source']??item['Source']??'').toString(),(item['value']??item['Value']??'').toString());}
    }
    if(found.isEmpty&&omdb['Ratings'] is List){
      for(final item in (omdb['Ratings'] as List).whereType<Map>()){add((item['Source']??'').toString(),(item['Value']??'').toString());}
    }
    return found.toList();
  }

  List<MediaTitle> _relatedTitles(MediaTitle current){
    final raw=_metadata['related']??_metadata['similar'];
    final unique=<String,MediaTitle>{};
    if(raw is List){
      for(final item in raw.whereType<Map>()){
        try{
          final title=MediaTitle.fromJson(Map<String,dynamic>.from(item));
          final slug=title.slug;
          if(slug!=null&&slug.isNotEmpty&&slug!=current.slug&&FamilyMode.allows(title))unique[slug]=title;
        }catch(_){}
      }
    }
    return unique.values.take(20).toList();
  }
  Widget _relatedRail(List<MediaTitle> titles,{required bool tv}){
    if(titles.isEmpty)return const SizedBox.shrink();
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Padding(padding:EdgeInsets.symmetric(vertical:12),child:Text('عناوین مشابه',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800))),
      SizedBox(height:tv?210:190,child:ListView.separated(scrollDirection:Axis.horizontal,itemCount:titles.length,separatorBuilder:(_,__)=>const SizedBox(width:10),itemBuilder:(context,i){
        final title=titles[i];
        void open(){if(FamilyMode.allows(title))context.push('/detail/'+Uri.encodeComponent(title.slug!));}
        final card=Column(children:[
          Expanded(child:ClipRRect(borderRadius:BorderRadius.circular(10),child:CachedNetworkImage(imageUrl:title.posterUrl??'',width:double.infinity,memCacheWidth:240,maxWidthDiskCache:360,fit:BoxFit.cover,errorWidget:(_,__,___)=>const Center(child:Icon(Icons.movie_outlined))))),
          Padding(padding:const EdgeInsets.all(5),child:Text(title.displayTitle,maxLines:1,overflow:TextOverflow.ellipsis)),
        ]);
        return SizedBox(width:tv?132:110,child:tv?TvFocusTile(onPressed:open,child:card):InkWell(onTap:open,borderRadius:BorderRadius.circular(10),child:card));
      })),
    ]);
  }

  String? _seriesStatus(MediaTitle t){
    if(t.type!='series'&&t.seasons.isEmpty)return null;
    final status=(t.status??'').trim().toLowerCase();
    return const {'returning series':'در حال پخش','ongoing':'در حال پخش','airing':'در حال پخش','ended':'پایان یافته','completed':'پایان یافته','canceled':'لغو شده','cancelled':'لغو شده','in production':'در حال تولید'}[status];
  }
  DateTime? _nextRelease(MediaTitle t){
    final now=DateTime.now();
    final dates=<DateTime>[
      if(latestCatalogueUpdate([_metadata['next_episode_air_date'],_metadata['next_air_date']]) case final DateTime date)date,
      for(final season in t.seasons)for(final episode in season.episodes)if(episode.publishedAt case final DateTime date)date,
    ].where((date)=>date.isAfter(now)).toList()..sort();
    return dates.isEmpty?null:dates.first;
  }
  String _dateLabel(DateTime value)=>persianDateLabel(value);
  List<String> _releaseFacts(MediaTitle t){
    final status=_seriesStatus(t);
    final next=_nextRelease(t);
    final release=t.releaseDate!=null?persianDateLabel(t.releaseDate!):(t.releaseLabel?.trim().isNotEmpty==true?toPersianDigits(t.releaseLabel):null);
    return [
      if(status!=null)status,
      if(release!=null)'تاریخ انتشار: '+release,
      if(next!=null)'قسمت بعد: '+_dateLabel(next),
      if(t.updatedAt!=null)'آخرین بروزرسانی: '+_dateLabel(t.updatedAt!),
    ];
  }
  KeyEventResult _tvScrollKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    if (_tvRelatedFocused || !_tvScroll.hasClients) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final step = MediaQuery.sizeOf(context).height < 540 ? 96.0 : 140.0;
    final delta = key == LogicalKeyboardKey.arrowDown ? step : (key == LogicalKeyboardKey.arrowUp ? -step : 0.0);
    if (delta == 0) return KeyEventResult.ignored;
    final position = _tvScroll.position;
    final target = (position.pixels + delta).clamp(position.minScrollExtent, position.maxScrollExtent).toDouble();
    if ((target - position.pixels).abs() < 1) return KeyEventResult.ignored;
    _tvScroll.animateTo(target, duration: const Duration(milliseconds: 160), curve: Curves.easeOut);
    return KeyEventResult.handled;
  }

  Widget _tvDetail(MediaTitle t) {
    final playable = t.streams.where(_tvPlayable).toList();
    final hasEpisodes = t.seasons.any((s) => s.episodes.any((e) => e.streams.any(_tvPlayable)));
    final omdb = _metadata['omdb'] is Map ? _metadata['omdb'] as Map : {};
    final roles = _creditRoles();
    final cast = _castList(omdb);
    final countries = _names(_metadata['countries'] ?? _metadata['country'] ?? omdb['Country']);
    final update = (_metadata['update_label'] ?? _metadata['last_episode_label'] ?? '').toString();
    final director = _roleNames(_metadata['director'] ?? omdb['Director'], roles['director']);
    final boxOffice = formatBoxOffice(t.boxOffice);
    const mainText = Color(0xFFF4F4F6);
    const secondaryText = Color(0xFFB8B8C2);
    return TvShell(location: '/home', handleBack: false, child: Scaffold(
      backgroundColor: const Color(0xFF121316),
      body: Stack(fit: StackFit.expand, children: [
        CachedNetworkImage(imageUrl: t.backdropUrl ?? t.posterUrl ?? '', memCacheWidth: 1440, maxWidthDiskCache: 1920, fit: BoxFit.cover, alignment: Alignment.centerLeft, errorWidget: (_, __, ___) => const SizedBox.shrink()),
        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft, colors: [Color(0xFA101114), Color(0xF0101114), Color(0xC8101114), Color(0x44101114)], stops: [0, .46, .74, 1]))),
        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x99000000), Color(0x28101114), Color(0xE8101114), Color(0xFF121316)], stops: [0, .24, .84, 1]))),
        LayoutBuilder(builder: (context, constraints) {
          final compact = constraints.maxHeight < 540;
          final font = compact ? 13.5 : 15.5;
          final infoWidth = (constraints.maxWidth * .58).clamp(420.0, 860.0).toDouble();
          return Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onKeyEvent: _tvScrollKey,
            child: Scrollbar(
              controller: _tvScroll,
              thumbVisibility: true,
              interactive: false,
              thickness: 4,
              radius: const Radius.circular(2),
              child: SingleChildScrollView(
                controller: _tvScroll,
                padding: EdgeInsets.fromLTRB(32, compact ? 18 : 34, 28, 32),
                child: Align(
                  alignment: Alignment.topRight,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: infoWidth),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (t.logoUrl != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: CachedNetworkImage(imageUrl: t.logoUrl!, height: compact ? 44 : 64, memCacheWidth: 480, fit: BoxFit.contain, errorWidget: (_, __, ___) => const SizedBox.shrink())),
                      Text(t.originalTitle?.isNotEmpty == true ? t.originalTitle! : t.displayTitle, style: TextStyle(fontSize: compact ? 25 : 34, fontWeight: FontWeight.w800, color: mainText), maxLines: 2, overflow: TextOverflow.ellipsis),
                      if (t.originalTitle != null && t.originalTitle != t.displayTitle)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(t.displayTitle, style: TextStyle(fontSize: font, color: secondaryText)),
                        ),
                      const SizedBox(height: 12),
                      Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                        if (t.rating != null) ...[
                          Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3), decoration: BoxDecoration(color: AppColors.rating, borderRadius: BorderRadius.circular(4)), child: Text(t.imdbRating != null ? 'IMDb' : '★', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 12))),
                          Text('${t.rating}/10', style: TextStyle(fontSize: font + 1, fontWeight: FontWeight.bold, color: mainText)),
                        ],
                        if (t.year != null) _tvPill(t.year.toString()),
                        if (t.ageRating?.isNotEmpty == true) _tvPill(t.ageRating!),
                        if (t.runtime != null) _tvPill('${t.runtime} دقیقه'),
                        if (t.hasVariant('dub')) _tvPill('دوبله فارسی'),
                        if (playable.any((s) => _hasVariant(s, 'sub')) || t.seasons.any((s) => s.episodes.any((e) => e.streams.any((v) => _hasVariant(v, 'sub'))))) _tvPill('زیرنویس'),
                      ]),
                      if (t.genres.isNotEmpty) Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                          for (final g in t.genres.take(6))
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xAA1B1D24),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.white12),
                              ),
                              child: Text(g.name, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: mainText)),
                            ),
                        ]),
                      ),
                      if (t.overview?.isNotEmpty == true)
                        Container(
                          margin: const EdgeInsets.only(top: 14),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0x99121318),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white10),
                          ),
                          child: Text(t.overview!, style: TextStyle(fontSize: font, height: 1.75, color: mainText)),
                        ),
                      const SizedBox(height: 16),
                      Wrap(spacing: 12, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                        if (playable.isNotEmpty || hasEpisodes)
                          TvFocusTile(
                            autofocus: true,
                            onPressed: () { if (hasEpisodes) { _tvEpisodes(t); } else { _startPlay(t); } },
                            child: Container(
                              width: 230,
                              height: 50,
                              decoration: BoxDecoration(color: TvColors.primary, borderRadius: BorderRadius.circular(10)),
                              child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                Icon(Icons.play_arrow, color: TvColors.onPrimary, size: 26),
                                SizedBox(width: 8),
                                Text('تماشای آنلاین', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: TvColors.onPrimary)),
                              ]),
                            ),
                          ),
                        if (playable.isEmpty && !hasEpisodes) const Text('لینک پخش در دسترس نیست'),
                        if (!FamilyMode.enabled.value)
                          TvFocusTile(
                            onPressed: _toggleSaved,
                            selected: _saved,
                            child: SizedBox(width: 50, height: 48, child: Icon(_saved ? Icons.bookmark : Icons.bookmark_border)),
                          ),
                        TvFocusTile(onPressed: () => context.pop(), child: const SizedBox(width: 50, height: 48, child: Icon(Icons.arrow_back))),
                      ]),
                      if (cast.isNotEmpty) ...[
                        const SizedBox(height: 22),
                        const Text('بازیگران', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: mainText)),
                        const SizedBox(height: 10),
                        Wrap(spacing: 12, runSpacing: 10, children: [
                          for (final person in cast.take(compact ? 4 : 6))
                            Container(
                              width: 92,
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                              decoration: BoxDecoration(
                                color: const Color(0x9916181E),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.white10),
                              ),
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                ClipOval(child: SizedBox(width: compact ? 42 : 52, height: compact ? 42 : 52, child: person.imageUrl == null ? const ColoredBox(color: Color(0xFF282A33), child: Icon(Icons.person_outline, color: Colors.white70)) : CachedNetworkImage(imageUrl: person.imageUrl!, memCacheWidth: 144, fit: BoxFit.cover, errorWidget: (_, __, ___) => const ColoredBox(color: Color(0xFF282A33), child: Icon(Icons.person_outline, color: Colors.white70))))),
                                const SizedBox(height: 6),
                                Text(person.name, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: mainText)),
                              ]),
                            ),
                        ]),
                      ],
                      if (countries.isNotEmpty || director.isNotEmpty || boxOffice != null || t.awards?.trim().isNotEmpty == true || update.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 18),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0x99121318),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white10),
                          ),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            if (countries.isNotEmpty) _tvInfo(Icons.flag_outlined, 'کشور', countries.take(3).toList()),
                            if (director.isNotEmpty) _tvInfo(Icons.movie_filter_outlined, 'کارگردان', [director]),
                            if (boxOffice != null) _tvInfo(Icons.payments_outlined, 'فروش گیشه', [boxOffice]),
                            if (t.awards?.trim().isNotEmpty == true) _tvInfo(Icons.emoji_events_outlined, 'جوایز', [t.awards!.trim()]),
                            if (update.isNotEmpty) _tvInfo(Icons.update, 'بروزرسانی', [update]),
                            for (final fact in _releaseFacts(t)) Padding(padding: const EdgeInsets.only(top: 6), child: Text(fact, style: const TextStyle(color: secondaryText, fontSize: 12.5))),
                          ]),
                        ),
                      Focus(
                        canRequestFocus: false,
                        skipTraversal: true,
                        onFocusChange: (value) => _tvRelatedFocused = value,
                        child: _relatedRail(_relatedTitles(t), tv: true),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          );
        }),
      ]),
    ));
  }

  bool _tvPlayable(Map<String, dynamic> s) => (s['url']?.toString() ?? '').isNotEmpty && s['playable'] != false && s['access_mode'] != 'paid';

  Widget _tvPill(String value) => Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: const Color(0xDD222222), borderRadius: BorderRadius.circular(20)), child: Text(value, style: const TextStyle(color: Color(0xFFF4F4F6))));

  Widget _tvInfo(IconData icon, String label, List<String> values) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
    Icon(icon, color: TvColors.focus, size: 22),
    const SizedBox(width: 10),
    SizedBox(width: 78, child: Text(label, style: const TextStyle(color: TvColors.secondaryText))),
    Expanded(child: Wrap(spacing: 8, runSpacing: 6, children: values.map(_tvPill).toList())),
  ]));

  Future<void> _tvEpisodes(MediaTitle t) async {
    if(!FamilyMode.allows(t)||t.seasons.isEmpty)return;
    int selected=0;
    int? recentSeason,recentEpisode;
    final history=FamilyMode.enabled.value?const <Map<String,dynamic>>[]:WatchHistory.read(context.read<DetailCubit>().prefs);
    final slug=t.slug??widget.slug??'';
    for(final item in history){
      if(item['slug']!=slug||item['completed']==true)continue;
      for(var s=0;s<t.seasons.length;s++){
        final season=t.seasons[s];
        for(var e=0;e<season.episodes.length;e++){
          final ep=season.episodes[e];
          final key='$slug:${season.id}:${season.number}:${ep.id}:${ep.number}';
          if(item['key']==key&&ep.streams.any(_tvPlayable)){
            recentSeason=s;recentEpisode=e;break;
          }
        }
        if(recentSeason!=null)break;
      }
      if(recentSeason!=null)break;
    }
    selected=recentSeason??0;
    final initialSeason = selected;
    var focusFirstEpisode = false;
    final result = await showDialog<List<int>>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, update) => AlertDialog(
      backgroundColor: const Color(0xFF181818),
      title: Text(t.displayTitle,maxLines:1,overflow:TextOverflow.ellipsis),
      content: SizedBox(width: 700, height: (MediaQuery.sizeOf(ctx).height*.64).clamp(160.0,440.0).toDouble(), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if(recentSeason!=null&&recentEpisode!=null&&!FamilyMode.enabled.value)Padding(padding:const EdgeInsets.only(bottom:8),child:TvFocusTile(autofocus:true,onPressed:()=>Navigator.pop(ctx,[recentSeason,recentEpisode]),child:Padding(padding:const EdgeInsets.all(8),child:Row(children:[const Icon(Icons.play_circle_fill,color:TvColors.focus),const SizedBox(width:10),Expanded(child:Text('ادامه تماشا • '+t.seasons[recentSeason].displayName+' • '+t.seasons[recentSeason].episodes[recentEpisode].displayLabel,maxLines:1,overflow:TextOverflow.ellipsis))])))),
        SizedBox(height: 46, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: t.seasons.length, separatorBuilder: (_, __) => const SizedBox(width: 8), itemBuilder: (_, i) => TvFocusTile(autofocus: recentSeason==null&&i == initialSeason, selected: selected == i, onPressed: () => update(() { selected = i; focusFirstEpisode = true; }), child: Padding(padding: const EdgeInsets.all(9), child: Text(t.seasons[i].displayName))))),
        const SizedBox(height: 14),
        Expanded(child: ListView.builder(key:ValueKey(selected),itemCount: t.seasons[selected].episodes.length, itemBuilder: (_, i) {
          final e = t.seasons[selected].episodes[i];
          final available = e.streams.any(_tvPlayable);
          final s=t.seasons[selected];
          final key='${t.slug??widget.slug??''}:${s.id}:${s.number}:${e.id}:${e.number}';
          final matches=history.where((item)=>item['key']==key);
          final progress=matches.isEmpty?0.0:WatchHistory.progress(matches.first);
                            final firstAvailable = t.seasons[selected].episodes.indexWhere((x) => x.streams.any(_tvPlayable));
          return Padding(padding: const EdgeInsets.only(bottom: 6), child: TvFocusTile(enabled:available, autofocus: focusFirstEpisode && i == firstAvailable, onPressed: () { if (available) Navigator.pop(ctx, [selected, i]); }, child: ListTile(
            leading: e.stillUrl == null ? const Icon(Icons.tv) : CachedNetworkImage(imageUrl: e.stillUrl!, memCacheWidth: 240, maxWidthDiskCache: 360, width: 84, height: 48, fit: BoxFit.cover, errorWidget: (_, __, ___) => const Icon(Icons.tv)),
            title: Text(e.displayLabel),
            subtitle: Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
              if(e.name?.isNotEmpty==true)Text(e.name!,maxLines:1,overflow:TextOverflow.ellipsis),
              Wrap(spacing:10,children:[if(available&&e.isRecentAt(DateTime.now()))const Text('جدید',style:TextStyle(color:TvColors.focus,fontWeight:FontWeight.bold)),if(e.runtime!=null)Text('${e.runtime} دقیقه'),if(progress>=.95)const Text('تماشا شده')]),
              if(progress>0)LinearProgressIndicator(value:progress,minHeight:3),
            ]),
            trailing: Icon(available ? Icons.play_circle_outline : Icons.lock_outline),
          )));
        })),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('بستن'))],
    )));
    if (!mounted || result == null || !FamilyMode.allows(t)) return;
    final season = t.seasons[result[0]];
    final ep = season.episodes[result[1]];
    await _startPlay(t, streams: ep.streams.where(_tvPlayable).toList(), episodeKey: '${season.id}:${season.number}:${ep.id}:${ep.number}', episodeLabel: '${season.displayName} - ${ep.displayLabel}');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body:FilmcaseLoading());
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(),
        body:FilmcaseRetry(onRetry:_load,title:'دریافت اطلاعات عنوان ناموفق بود'),
      );
    }
    final t = _title;
    if (t == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('یافت نشد')));
    }
    if (!FamilyMode.allows(t)) return Scaffold(appBar: AppBar(), body: const Center(child: Text('این عنوان در حالت کودک در دسترس نیست')));
    if (TvDevice.active) return _tvDetail(t);
    final playable = t.streams.where(_tvPlayable).toList();
    final downloadable = t.streams.where(_downloadable).toList();
    final season = t.seasons.isEmpty ? null : t.seasons[_seasonIndex.clamp(0,t.seasons.length-1).toInt()];
    final allStreams = [...t.streams,...t.seasons.expand((s)=>s.episodes).expand((e)=>e.streams)];
    final dubbed = allStreams.any((s)=>_hasVariant(s,'dub'));
    final subtitled = allStreams.any((s)=>_hasVariant(s,'sub'));
    final omdb = _metadata['omdb'] is Map ? _metadata['omdb'] as Map : {};
    final roles = _creditRoles();
    final countries = _names(_metadata['countries']??_metadata['country']??omdb['Country']);
    final cast = _castList(omdb);
    final ratings = _ratings(omdb);
    final infoFields = <String,String>{
      'کارگردان': _roleNames(_metadata['director']??omdb['Director'], roles['director']),
      'نویسنده': _roleNames(_metadata['writer']??omdb['Writer'], roles['writer']),
      'جوایز': (t.awards??'').trim(),
      'تعداد رأی IMDb': (t.imdbVotes??'').trim(),
      'امتیاز متاکریتیک': t.metascore?.toString()??'',
      'امتیاز راتن تومیتوز': t.rtScore!=null?'${toPersianDigits(t.rtScore)}٪':'',
      'تاریخ انتشار': t.releaseDate!=null?persianDateLabel(t.releaseDate!,includeGregorian:true):(t.releaseLabel?.trim().isNotEmpty==true?toPersianDigits(t.releaseLabel):''),
      'زبان اصلی': t.languages.join('، '),
      'فروش گیشه': formatBoxOffice(t.boxOffice)??'',
      'محصول': (t.production??'').trim(),
      'تعداد فصل اعلام‌شده': t.totalSeasons?.toString()??'',
    };
    final qualities = allStreams.map((s)=>(s['quality_label']??s['quality']??'').toString()).where((s)=>s.isNotEmpty).toSet().join(' / ');
    final related=_relatedTitles(t);
    final shownEpisodes = season?.episodes.where((e)=>_episodeVariant.isEmpty||e.streams.any((s)=>_hasVariant(s,_episodeVariant))).toList()??[];
    final tabs = <int,String>{0:'معرفی و عوامل',1:'پخش و دانلود',if(related.isNotEmpty)2:'عناوین مشابه',if(!FamilyMode.enabled.value)3:'نظرات'};
    return Scaffold(
      body: ListView(padding:EdgeInsets.zero,children:[
        SizedBox(height:(MediaQuery.sizeOf(context).height*.47).clamp(280.0,430.0).toDouble(),child:Stack(fit:StackFit.expand,children:[
          CachedNetworkImage(imageUrl: t.backdropUrl??t.posterUrl??'', memCacheWidth: 1440, maxWidthDiskCache: 1920,fit:BoxFit.cover,errorWidget:(_,__,___)=>const ColoredBox(color:AppColors.surface)),
          const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Colors.black54,Color(0x66000000),Colors.transparent,AppColors.background],stops:[0,.3,.62,1]))),
          Positioned(top:MediaQuery.paddingOf(context).top+8,left:12,right:12,child:Row(children:[
            _heroButton(Icons.arrow_forward,'بازگشت',()=>context.pop()),
            const Spacer(),
            if(!FamilyMode.enabled.value)_heroButton(_saved?Icons.bookmark:Icons.bookmark_border,'لیست تماشا',_toggleSaved),
            const SizedBox(width:8),
            if(!FamilyMode.enabled.value)_heroButton(Icons.share,'اشتراک‌گذاری',()=>_shareTitle(t)),
            const SizedBox(width:8),
            _heroButton(Icons.flag_outlined,'گزارش مشکل',()=>showPlaybackReport(context,t.displayTitle,t.slug)),
          ])),
          Positioned(bottom:8,left:16,right:16,child:Row(crossAxisAlignment:CrossAxisAlignment.end,children:[
            if(t.posterUrl?.isNotEmpty==true) ClipRRect(borderRadius:BorderRadius.circular(16),child:CachedNetworkImage(imageUrl: t.posterUrl!, memCacheWidth: 480, maxWidthDiskCache: 720,width:96,height:144,fit:BoxFit.cover,errorWidget:(_,__,___)=>const SizedBox.shrink())),
            const SizedBox(width:14),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              if(t.logoUrl!=null)Padding(padding:const EdgeInsets.only(bottom:8),child:CachedNetworkImage(imageUrl:t.logoUrl!,height:56,memCacheWidth:480,fit:BoxFit.contain,errorWidget:(_,__,___)=>const SizedBox.shrink())),
              Text(t.displayTitle,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:24,fontWeight:FontWeight.w800,height:1.35)),
              if(t.originalTitle!=null&&t.originalTitle!=t.displayTitle) Text(t.originalTitle!,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(color:AppColors.muted,fontSize:14)),
            ])),
          ])),
        ])),
        Padding(padding:const EdgeInsets.fromLTRB(16,12,16,32),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Wrap(spacing:8,runSpacing:8,children:[
            _badge(t.seasons.isNotEmpty||t.type=='series'?'سریال':'فیلم',accent:true),
            if(dubbed)_badge('دوبله',icon:Icons.mic,accent:true),
            if(subtitled)_badge('زیرنویس',icon:Icons.closed_caption),
            if(t.year!=null)_badge(t.year.toString()),
            if(t.rating!=null)_badge((t.imdbRating!=null?'IMDb ':'')+t.rating!.toStringAsFixed(1),icon:Icons.star),
            if(t.metascore!=null)_badge('متاکریتیک ${toPersianDigits(t.metascore)}',icon:Icons.speed),
            if(t.rtScore!=null)_badge('تومیتوز ${toPersianDigits(t.rtScore)}٪',icon:Icons.local_movies_outlined),
            if(t.ageRating?.isNotEmpty==true)_badge(t.ageRating!),
          ]),
          if(_releaseFacts(t).isNotEmpty)Padding(padding:const EdgeInsets.only(top:12),child:Wrap(spacing:8,runSpacing:6,children:[for(final fact in _releaseFacts(t))_badge(fact,icon:Icons.event_note)])),
          if(t.genres.isNotEmpty)...[const SizedBox(height:12),Wrap(spacing:8,runSpacing:6,children:[for(final g in t.genres)_genreChip(g.name)])],
          const SizedBox(height:24),
          Row(children:[
            Expanded(child:ElevatedButton.icon(style:ElevatedButton.styleFrom(minimumSize:const Size(0,56),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14))),onPressed:season!=null?_showEpisodes:playable.isNotEmpty?()=>_startPlay(t,streams:playable):null,icon:const Icon(Icons.play_arrow,size:28),label:const Text('پخش',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800)))),
            if(!FamilyMode.enabled.value&&(season!=null?allStreams.any(_downloadable):downloadable.isNotEmpty))...[
              const SizedBox(width:10),
              Tooltip(message:'دانلود',child:OutlinedButton(style:OutlinedButton.styleFrom(minimumSize:const Size(56,56),padding:EdgeInsets.zero,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14))),onPressed:season!=null?_showEpisodes:()=>_startDownload(t,streams:downloadable),child:const Icon(Icons.download,color:AppColors.primary,size:24))),
            ],
          ]),
          if (t.trailerUrl?.trim().isNotEmpty == true)...[
            const SizedBox(height:12),
            SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:()=>_playTeaser(t),icon:const Icon(Icons.play_circle_outline,color:AppColors.primary),label:const Text('پخش تیزر'))),
          ],
          if(!FamilyMode.enabled.value)...[
            const SizedBox(height:12),
            SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:()=>_shareTitle(t),icon:const Icon(Icons.share,color:AppColors.primary),label:const Text('اشتراک‌گذاری عنوان'))),
          ],
          const SizedBox(height:16),
          LayoutBuilder(builder:(context,box)=>Wrap(spacing:8,runSpacing:8,children:[
            if(t.runtime!=null)_spec(box.maxWidth,Icons.schedule,'مدت زمان',t.runtime.toString()+' دقیقه'),
            if(countries.isNotEmpty)_spec(box.maxWidth,Icons.public,'کشور',countries.join('، ')),
            if(dubbed||subtitled)_spec(box.maxWidth,Icons.mic,'صدا و زیرنویس',[if(dubbed)'دوبله فارسی',if(subtitled)'زیرنویس'].join('، ')),
            if(season!=null||qualities.isNotEmpty)_spec(box.maxWidth,Icons.hd_outlined,'لینک و کیفیت',season!=null?t.seasons.length.toString()+' فصل':qualities),
          ])),
          const SizedBox(height:20),
          Container(padding:const EdgeInsets.all(4),decoration:BoxDecoration(color:AppColors.surface,border:Border.all(color:AppColors.border),borderRadius:BorderRadius.circular(17)),child:Row(children:[
            for(final tab in tabs.entries) Expanded(child:InkWell(borderRadius:BorderRadius.circular(13),onTap:(){setState(()=>_section=tab.key);if(tab.key==3)_reloadComments();},child:Container(padding:const EdgeInsets.symmetric(vertical:13,horizontal:3),decoration:BoxDecoration(color:_section==tab.key?AppColors.primary:Colors.transparent,borderRadius:BorderRadius.circular(13)),child:Text(tab.value,textAlign:TextAlign.center,maxLines:2,style:TextStyle(fontSize:12,fontWeight:FontWeight.bold,color:_section==tab.key?Colors.black:AppColors.muted))))),
          ])),
          if(_section==0)...[
            if(t.overview?.isNotEmpty==true)...[
              const SizedBox(height:20),const Text('خلاصه داستان',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
              const SizedBox(height:8),Text(t.overview!,maxLines:_expandedOverview?null:4,overflow:_expandedOverview?null:TextOverflow.ellipsis,style:const TextStyle(fontSize:14,height:1.7,color:AppColors.onSurface)),
              if(t.overview!.length>160)TextButton(onPressed:()=>setState(()=>_expandedOverview=!_expandedOverview),child:Text(_expandedOverview?'نمایش کمتر':'ادامه داستان')),
            ],
            for(final field in infoFields.entries)
              if(field.value.trim().isNotEmpty)Padding(padding:const EdgeInsets.only(top:12),child:Text(field.key+': '+toPersianDigits(field.value.trim()==''?'':field.value.trim()),style:const TextStyle(height:1.6))),
            if(ratings.isNotEmpty)...[const SizedBox(height:12),Wrap(spacing:8,runSpacing:8,children:[for(final score in ratings)_badge(score,icon:Icons.star_outline)])],
            if(cast.isNotEmpty)...[const SizedBox(height:16),const Text('بازیگران',style:TextStyle(fontSize:17,fontWeight:FontWeight.bold)),const SizedBox(height:8),SizedBox(height:128,child:ListView.separated(scrollDirection:Axis.horizontal,itemCount:cast.length,separatorBuilder:(_,__)=>const SizedBox(width:10),itemBuilder:(context,index){final person=cast[index];return SizedBox(width:88,child:Column(children:[Container(padding:const EdgeInsets.all(2),decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:AppColors.border,width:1.5)),child:ClipOval(child:SizedBox(width:60,height:60,child:person.imageUrl==null?const ColoredBox(color:AppColors.surface,child:Icon(Icons.person_outline)):CachedNetworkImage(imageUrl:person.imageUrl!,memCacheWidth:144,fit:BoxFit.cover,errorWidget:(_,__,___)=>const ColoredBox(color:AppColors.surface,child:Icon(Icons.person_outline)))))),const SizedBox(height:8),Text(person.name,maxLines:2,overflow:TextOverflow.ellipsis,textAlign:TextAlign.center,style:const TextStyle(fontSize:12))]));}))],
          ],
          if(_section==1)...[
            const SizedBox(height:20),
            for(final group in groupMediaSources(t.streams.where((s)=>_tvPlayable(s)||(!FamilyMode.enabled.value&&_downloadable(s))).toList()).entries)...[
              Padding(padding:const EdgeInsets.only(top:12,bottom:8),child:Text(group.key,style:const TextStyle(fontWeight:FontWeight.w800,color:AppColors.primary))),
              for(final stream in group.value) Padding(padding:const EdgeInsets.only(bottom:8),child:Card(child:ListTile(title:Text(mediaQualityLabel(stream)),subtitle:Text(isHlsMedia(stream)?'فقط پخش آنلاین':mediaSizeLabel(stream)),trailing:!FamilyMode.enabled.value&&_downloadable(stream)?TextButton.icon(onPressed:()=>_downloadMain(t,stream),icon:const Icon(Icons.download,size:18),label:const Text('دانلود اصلی')):null)))
            ],
            if(season!=null)...[
              Text('فصل‌ها و قسمت‌ها',key:_episodesAnchor,style:const TextStyle(fontSize:19,fontWeight:FontWeight.w800)),
              const SizedBox(height:12),
              Wrap(spacing:8,runSpacing:6,children:[for(int j=0;j<t.seasons.length;j++)ChoiceChip(label:Text(t.seasons[j].displayName),selected:_seasonIndex==j,onSelected:(_)=>setState((){_seasonIndex=j;_episodeVariant='';}))]),
              const SizedBox(height:12),
              Wrap(spacing:8,runSpacing:6,children:[for(final v in const {'':'همه نسخه‌ها','dub':'دوبله','sub':'زیرنویس'}.entries)if(v.key.isEmpty||season.episodes.any((e)=>e.streams.any((s)=>_hasVariant(s,v.key))))ChoiceChip(label:Text(v.value),selected:_episodeVariant==v.key,onSelected:(_)=>setState(()=>_episodeVariant=v.key))]),
              const SizedBox(height:14),
              Row(children:[Expanded(child:Text(shownEpisodes.length.toString()+' قسمت',style:const TextStyle(color:AppColors.muted))),if(!FamilyMode.enabled.value&&shownEpisodes.any((e)=>e.streams.any((s)=>_downloadable(s)&&(_episodeVariant.isEmpty||_hasVariant(s,_episodeVariant)))))OutlinedButton.icon(onPressed:_batchBusy?null:()=>_downloadSeason(t,season,shownEpisodes),icon:const Icon(Icons.download),label:Text(_batchBusy?'در حال افزودن':'دانلود فصل'))]),
              for(final ep in shownEpisodes)_episodeCard(t,season,ep),
              if(shownEpisodes.isEmpty)const Padding(padding:EdgeInsets.all(16),child:Text('قسمتی در دسترس نیست')),
            ],
            if(season==null&&t.streams.isEmpty)const Text('لینکی موجود نیست'),
          ],
          if(_section==2) ...[
            const SizedBox(height:16),
            _relatedRail(related,tv:false),
          ],
          if(_section==3 && !FamilyMode.enabled.value)...[
            const SizedBox(height:16),
            _commentsSection(t),
          ],
        ])),
      ]),
    );
  }
  Future<void> _reloadComments() async {
    final slug = _title?.slug ?? widget.slug;
    if (slug == null || slug.isEmpty || TvDevice.active) return;
    try {
      final resp = await context.read<DetailCubit>().api.getRaw('/titles/${Uri.encodeComponent(slug)}/comments');
      if (!resp.isSuccessful || !mounted) return;
      final decoded = _decode(resp.rawBody);
      if (decoded is! Map) return;
      final data = decoded['data'] is List ? decoded['data'] : const [];
      final summary = decoded['summary'] is Map ? Map<String, dynamic>.from(decoded['summary'] as Map) : null;
      setState(() {
        _metadata = {..._metadata, 'comments': data, if (summary != null) 'comments_summary': summary};
      });
    } catch (_) {}
  }

  Future<void> _submitComment(MediaTitle t) async {
    if (_commentBusy || FamilyMode.enabled.value || TvDevice.active) return;
    final slug = t.slug ?? widget.slug;
    if (slug == null || slug.isEmpty) return;
    final name = _commentName.text.trim();
    final body = _commentBody.text.trim();
    if (name.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نام خود را کامل‌تر بنویسید')));
      return;
    }
    if (body.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('متن نظر را کامل‌تر بنویسید')));
      return;
    }
    setState(() => _commentBusy = true);
    try {
      final resp = await context.read<DetailCubit>().api.postRaw('/titles/${Uri.encodeComponent(slug)}/comments', body: {
        'author_name': name,
        'rating': _commentRating,
        'body': body,
      });
      if (!mounted) return;
      if (resp.isSuccessful) {
        _commentBody.clear();
        _commentRating = null;
        FocusScope.of(context).unfocus();
        await _reloadComments();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نظر شما ثبت شد')));
      } else {
        String error = resp.errorMessage ?? 'ثبت نظر ناموفق بود';
        final decoded = _decode(resp.rawBody);
        if (decoded is Map && decoded['message'] != null) error = decoded['message'].toString();
        if (decoded is Map && decoded['errors'] is Map) {
          final first = (decoded['errors'] as Map).values.first;
          if (first is List && first.isNotEmpty) error = first.first.toString();
        }
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ثبت نظر ناموفق بود')));
    } finally {
      if (mounted) setState(() => _commentBusy = false);
    }
  }

  Widget _commentsSection(MediaTitle t) {
    final comments = MediaComment.parse(_metadata['comments']);
    final summary = _metadata['comments_summary'] is Map ? Map<String, dynamic>.from(_metadata['comments_summary'] as Map) : const <String, dynamic>{};
    final avg = summary['rating_avg'];
    final ratingCount = catalogueInt(summary['rating_count']) ?? 0;
    final count = catalogueInt(summary['count']) ?? comments.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Expanded(child: Text('نظرات کاربران', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
        if (avg != null && ratingCount > 0) Text('★ ${toPersianDigits(avg.toString())} از ۱۰ (${toPersianDigits(ratingCount)} رأی)', style: const TextStyle(color: AppColors.rating, fontWeight: FontWeight.bold, fontSize: 12)),
      ]),
      const SizedBox(height: 10),
      Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('ثبت نظر و امتیاز', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        TextField(controller: _commentName, enabled: !_commentBusy, maxLength: 80, decoration: const InputDecoration(labelText: 'نام شما', counterText: '')),
        const SizedBox(height: 10),
        DropdownButtonFormField<int?>(
          key: ValueKey<int?>(_commentRating),
          initialValue: _commentRating,
          decoration: const InputDecoration(labelText: 'امتیاز شما (اختیاری)'),
          items: [const DropdownMenuItem<int?>(value: null, child: Text('بدون امتیاز')), for (int r = 10; r >= 1; r--) DropdownMenuItem<int?>(value: r, child: Text('${toPersianDigits(r)} از ۱۰'))],
          onChanged: _commentBusy ? null : (v) => setState(() => _commentRating = v),
        ),
        const SizedBox(height: 10),
        TextField(controller: _commentBody, enabled: !_commentBusy, minLines: 3, maxLines: 6, maxLength: 2000, decoration: const InputDecoration(labelText: 'متن نظر', alignLabelWithHint: true, counterText: '')),
        const SizedBox(height: 6),
        FilledButton.icon(onPressed: _commentBusy ? null : () => _submitComment(t), icon: const Icon(Icons.send_outlined, size: 18), label: Text(_commentBusy ? 'در حال ارسال…' : 'ثبت نظر')),
      ]))),
      const SizedBox(height: 16),
      if (comments.isEmpty)
        const Text('هنوز نظری ثبت نشده است. اولین نفر باشید که دیدگاه خود را می‌نویسد.', style: TextStyle(color: AppColors.muted, height: 1.7))
      else
        for (final comment in comments) Padding(padding: const EdgeInsets.only(bottom: 10), child: Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(comment.authorName, style: const TextStyle(fontWeight: FontWeight.bold))),
            if (comment.rating != null) Text('★ ${toPersianDigits(comment.rating!)}/۱۰', style: const TextStyle(color: AppColors.rating, fontWeight: FontWeight.bold, fontSize: 12)),
          ]),
          if (comment.createdAt != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(persianDateLabel(comment.createdAt!), style: const TextStyle(color: AppColors.muted, fontSize: 11))),
          const SizedBox(height: 6),
          Text(comment.body, style: const TextStyle(height: 1.7)),
        ])))),
      if (count > comments.length) Padding(padding: const EdgeInsets.only(top: 4), child: Text('${toPersianDigits(count)} نظر ثبت شده است.', style: const TextStyle(color: AppColors.muted, fontSize: 12))),
    ]);
  }

  Future<void> _shareTitle(MediaTitle title) async {
    if(TvDevice.active||FamilyMode.enabled.value)return;
    final text=[
      title.displayTitle,
      if(title.originalTitle!=null&&title.originalTitle!=title.displayTitle)title.originalTitle!,
      [
        if(title.type=='series'||title.seasons.isNotEmpty)'سریال' else 'فیلم',
        if(title.year!=null)title.year.toString(),
        if(title.rating!=null)'امتیاز IMDb ${title.rating!.toStringAsFixed(1)}',
      ].join(' • '),
      if(title.genres.isNotEmpty)title.genres.take(3).map((g)=>g.name).join('، '),
      if(title.overview?.trim().isNotEmpty==true)title.overview!.trim(),
      'تماشا در فیلم کیس: ${ApiConstants.baseHost}',
    ].where((line)=>line.trim().isNotEmpty).join('\n');
    try {
      await const MethodChannel('filmcase/share').invokeMethod<void>('shareText',{'text':text});
    } catch (_) {
      if(!mounted)return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('اشتراک‌گذاری در این دستگاه در دسترس نیست')));
    }
  }

  Future<void> _playTeaser(MediaTitle t) async {
    final url = (t.trailerUrl ?? '').trim();
    if (url.isEmpty) return;
    final isDirect = RegExp(r'\.(mp4|m3u8|webm|mov)(\?|$)', caseSensitive: false).hasMatch(url);
    if (isDirect) {
      final query = Uri(queryParameters: {
        'url': url,
        'title': '${t.displayTitle} — تیزر',
        'slug': t.slug ?? '',
        'mediaKey': 'trailer:${t.slug}',
        if (t.posterUrl != null) 'poster': t.posterUrl!,
      }).query;
      await context.push('/player?$query');
      return;
    }
    final uri = Uri.tryParse(url);
    if (uri != null) {
      try {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('امکان پخش تیزر وجود ندارد')));
        }
      }
    }
  }

  void _showEpisodes() {
    setState(()=>_section=1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target=_episodesAnchor.currentContext;
      if(mounted&&target!=null) Scrollable.ensureVisible(target,duration:const Duration(milliseconds:300),alignment:0.06);
    });
  }

  Future<void> _downloadSeason(MediaTitle t,MediaSeason season,List<MediaEpisode> episodes) async {
    if(_batchBusy||FamilyMode.enabled.value||TvDevice.active)return;
    final options=<String,Map<MediaEpisode,Map<String,dynamic>>>{};
    for(final ep in episodes){
      for(final stream in ep.streams.where(_downloadable)){
        if(_episodeVariant.isNotEmpty&&!_hasVariant(stream,_episodeVariant))continue;
        final quality=(stream['quality_label']??stream['quality']??'اصلی').toString();
        final audio=(stream['audio_tag']??stream['variant']??'').toString();
        final key=[quality,if(audio.isNotEmpty)audio].join(' • ');
        (options[key]??=<MediaEpisode,Map<String,dynamic>>{}).putIfAbsent(ep,()=>stream);
      }
    }
    if(options.isEmpty)return;
    final chosen=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:const Text('دانلود فصل'),content:SizedBox(width:320,child:ListView(shrinkWrap:true,children:[
      const Text('کیفیت و نسخه را انتخاب کنید. فقط قسمت‌هایی که لینک مجاز دارند به صف اضافه می‌شوند.'),
      for(final option in options.entries)ListTile(title:Text(option.key),subtitle:Text(option.value.length.toString()+' قسمت'),onTap:()=>Navigator.pop(ctx,option.key)),
    ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('انصراف'))]));
    if(!mounted||chosen==null||FamilyMode.enabled.value)return;
    setState(()=>_batchBusy=true);
    int count=0;
    try{
      final prefs=context.read<DetailCubit>().prefs;
      for(final entry in options[chosen]!.entries){
        if(!mounted||FamilyMode.enabled.value)break;
        final s=entry.value,ep=entry.key;
        final result=await context.read<DetailCubit>().downloads.enqueueDownload(title:t.displayTitle+' - '+season.displayName+' - '+ep.displayLabel,subtitle:t.year?.toString(),posterUrl:t.posterUrl,qualityLabel:(s['quality_label']??s['quality']??'اصلی').toString(),audioTag:s['audio_tag']?.toString(),sourceUrl:s['url'].toString(),subtitleUrl:(s['subtitle_url']??s['subtitleUrl'])?.toString(),wifiOnly:prefs.getBool('filmcase_wifi_only')??false);
        if(result!=null)count++;
      }
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(count.toString()+' قسمت در صف دانلود یا دانلودهای موجود قرار دارد')));
    }finally{if(mounted)setState(()=>_batchBusy=false);}
  }
  bool _downloadable(Map<String,dynamic> s)=>_tvPlayable(s)&&!isHlsMedia(s)&&!isHlsStreamUrl(s['url'].toString());
  Widget _heroButton(IconData icon,String hint,VoidCallback action)=>IconButton.filled(style:IconButton.styleFrom(backgroundColor:Colors.black54,foregroundColor:Colors.white),tooltip:hint,onPressed:action,icon:Icon(icon));
  Widget _badge(String label,{IconData? icon,bool accent=false})=>Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:7),decoration:BoxDecoration(color:accent?AppColors.softPrimary:AppColors.surface,borderRadius:BorderRadius.circular(12),border:Border.all(color:accent?AppColors.primary:AppColors.border)),child:Row(mainAxisSize:MainAxisSize.min,children:[if(icon!=null)...[Icon(icon,size:15,color:icon==Icons.star?AppColors.rating:accent?AppColors.primary:AppColors.muted),const SizedBox(width:5)],Text(label,style:TextStyle(fontSize:12,color:accent?AppColors.primary:AppColors.onSurface))]));
  Widget _genreChip(String label)=>Container(padding:const EdgeInsets.symmetric(horizontal:11,vertical:6),decoration:BoxDecoration(color:AppColors.surface,borderRadius:BorderRadius.circular(20),border:Border.all(color:AppColors.border)),child:Row(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.local_offer_outlined,size:13,color:AppColors.muted),const SizedBox(width:5),Text(label,style:const TextStyle(fontSize:12,color:AppColors.onSurface))]));
  Widget _spec(double width,IconData icon,String title,String value)=>Container(width:(width-8)/2,padding:const EdgeInsets.all(11),decoration:BoxDecoration(color:AppColors.surface,border:Border.all(color:AppColors.border),borderRadius:BorderRadius.circular(16)),child:Row(children:[Container(padding:const EdgeInsets.all(8),decoration:BoxDecoration(color:AppColors.softPrimary,borderRadius:BorderRadius.circular(11)),child:Icon(icon,color:AppColors.primary,size:19)),const SizedBox(width:9),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(color:AppColors.muted,fontSize:11)),Text(value,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:12))]))]));
  Widget _episodeCard(MediaTitle t,MediaSeason season,MediaEpisode ep){
    final streams=ep.streams.where((s)=>_episodeVariant.isEmpty||_hasVariant(s,_episodeVariant)).toList();
    final name=ep.name?.trim();
    final dub=streams.any((s)=>_hasVariant(s,'dub')),sub=streams.any((s)=>_hasVariant(s,'sub'));
    final key='${season.id}:${season.number}:${ep.id}:${ep.number}';
    final label='${season.displayName} - ${ep.displayLabel}';
    final history=FamilyMode.enabled.value?const <Map<String,dynamic>>[]:WatchHistory.read(context.read<DetailCubit>().prefs);
    final matches=history.where((e)=>e['key']=='${t.slug??widget.slug??''}:$key');
    final watched=matches.isEmpty?0.0:WatchHistory.progress(matches.first);
    return Padding(padding:const EdgeInsets.only(top:10),child:Card(child:Padding(padding:const EdgeInsets.all(10),child:Row(children:[
      ClipRRect(borderRadius:BorderRadius.circular(12),child:SizedBox(width:76,height:60,child:Stack(fit:StackFit.expand,children:[
        const ColoredBox(color:Color(0xFF202020)),
        if(ep.stillUrl?.isNotEmpty==true)CachedNetworkImage(imageUrl:ep.stillUrl!,memCacheWidth:240,fit:BoxFit.cover,errorWidget:(_,__,___)=>const SizedBox.shrink()),
        Align(alignment:Alignment.bottomRight,child:Container(color:Colors.black87,padding:const EdgeInsets.all(4),child:Text(ep.number?.toString()??ep.displayLabel,maxLines:1,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold,fontSize:12)))),
      ]))),
      const SizedBox(width:10),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(ep.displayLabel,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.bold)),
        if(name!=null&&name.isNotEmpty&&name!=ep.displayLabel)Text(name,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:AppColors.muted,fontSize:11)),
        const SizedBox(height:5),
        Wrap(spacing:6,runSpacing:4,children:[if(ep.isRecentAt(DateTime.now())&&streams.any(_tvPlayable))const Text('جدید',style:TextStyle(color:AppColors.primary,fontWeight:FontWeight.bold,fontSize:11)),if(streams.any(isHlsMedia))const Text('پخش آنلاین HLS',style:TextStyle(fontSize:11)),if(dub)const Text('دوبله',style:TextStyle(color:AppColors.primary,fontSize:11)),if(sub)const Text('زیرنویس',style:TextStyle(fontSize:11)),if(ep.runtime!=null)Text(ep.runtime.toString()+' دقیقه',style:const TextStyle(color:AppColors.muted,fontSize:11))]),
        if(watched>0)...[const SizedBox(height:6),LinearProgressIndicator(value:watched,minHeight:3),if(watched>=.95)const Text('تماشا شده',style:TextStyle(fontSize:11,color:AppColors.muted))],
      ])),
      if(!FamilyMode.enabled.value&&streams.any(_downloadable))IconButton(tooltip:'دانلود قسمت',icon:const Icon(Icons.download_outlined),onPressed:streams.any(_downloadable)?()=>_startDownload(t,streams:streams,episodeLabel:label):null),
      IconButton.filled(style:IconButton.styleFrom(backgroundColor:AppColors.softPrimary,foregroundColor:AppColors.primary),tooltip:'پخش قسمت',icon:const Icon(Icons.play_arrow),onPressed:streams.any(_tvPlayable)?()=>_startPlay(t,streams:streams,episodeKey:key,episodeLabel:label):null),
    ]))));
  }

  @override
  void dispose() {
    _tvScroll.dispose();
    _commentName.dispose();
    _commentBody.dispose();
    super.dispose();
  }
}
