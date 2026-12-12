import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_constants.dart';
import '../../core/di/service_locator.dart';
import '../../core/family/family_mode.dart';
import '../../core/models/filmcase_models.dart';
import '../../core/ui/filmcase_ui.dart';
import '../tv/tv_catalog.dart';
import 'release_calendar.dart';

class ReleaseCalendarScreen extends StatefulWidget{
  const ReleaseCalendarScreen({super.key});
  @override
  State<ReleaseCalendarScreen> createState()=>_ReleaseCalendarScreenState();
}
class _ReleaseCalendarScreenState extends State<ReleaseCalendarScreen>{
  final _api=sl<ApiClient>();
  List<MediaTitle> _titles=[];
  bool _loading=true,_failed=false,_partial=false;
  int _generation=0,_offset=0;
  bool _todayOnly=false;
  static const _days=['دوشنبه','سه‌شنبه','چهارشنبه','پنجشنبه','جمعه','شنبه','یکشنبه'];
  @override
  void initState(){super.initState();_load();}
  @override
  void dispose(){++_generation;super.dispose();}
  Future<void> _load()async{
    if(FamilyMode.enabled.value)return;
    final generation=++_generation;
    setState((){_loading=true;_failed=false;_partial=false;});
    final titles=<String,MediaTitle>{};
    var partial=false;
    try{
      final response=await _api.getRaw(ApiConstants.endpointTitles,queryParams:{'type':'series','sort':'updated'});
      if(!response.isSuccessful)throw StateError('catalogue');
      final page=PaginatedTitles.fromJson(jsonDecode(response.rawBody));
      final candidates=page.items.where(FamilyMode.allows).where((t)=>t.slug!=null&&t.slug!.isNotEmpty).take(16).toList();
      partial=page.nextPageUrl?.isNotEmpty==true||page.items.length>16;
      for(var index=0;index<candidates.length;index+=4){
        if(!mounted||generation!=_generation||FamilyMode.enabled.value)return;
        await Future.wait(candidates.skip(index).take(4).map((title)async{
          try{
            if(title.seasons.any((s)=>s.episodes.any((e)=>e.publishedAt!=null))){titles[title.slug!]=title;return;}
            final res=await _api.getRaw('/titles/'+Uri.encodeComponent(title.slug!));
            if(!res.isSuccessful){partial=true;return;}
            final decoded=jsonDecode(res.rawBody);
            if(decoded is! Map){partial=true;return;}
            final data=decoded['data'] is Map?decoded['data'] as Map:decoded;
            final item=data['title'] is Map?data['title'] as Map:data;
            final full=MediaTitle.fromJson(Map<String,dynamic>.from(item));
            if(FamilyMode.allows(full)&&full.slug==title.slug)titles[title.slug!]=full;
          }catch(_){partial=true;}
        }));
      }
      if(!mounted||generation!=_generation||FamilyMode.enabled.value)return;
      setState((){_titles=titles.values.toList();_partial=partial;_loading=false;});
    }catch(_){if(mounted&&generation==_generation)setState((){_failed=true;_loading=false;});}
  }
  Widget _action(String label,IconData icon,VoidCallback action,{bool selected=false}){
    final child=Padding(padding:const EdgeInsets.all(10),child:Row(mainAxisSize:MainAxisSize.min,children:[Icon(icon,size:18),const SizedBox(width:5),Text(label)]));
    return TvDevice.active?TvFocusTile(onPressed:action,selected:selected,child:child):OutlinedButton(onPressed:action,child:child);
  }
  @override
  Widget build(BuildContext context){
    if(FamilyMode.enabled.value)return const Scaffold(body:Center(child:Text('در حالت کودک در دسترس نیست')));
    final now=calendarDay(DateTime.now());
    final start=_todayOnly?now:DateTime(now.year,now.month,now.day-((now.weekday+1)%7)+7*_offset);
    final end=_todayOnly?now:DateTime(start.year,start.month,start.day+6);
    final rows=catalogueReleases(_titles.where(FamilyMode.allows),start,end);
    return Scaffold(appBar:AppBar(title:const Text('تقویم سریال‌ها'),actions:[IconButton(tooltip:'بروزرسانی',onPressed:_loading?null:_load,icon:const Icon(Icons.refresh))]),body:_loading?const FilmcaseLoading():_failed?FilmcaseRetry(onRetry:_load,title:'دریافت تقویم ناموفق بود'):Column(children:[
      Padding(padding:const EdgeInsets.all(12),child:Wrap(spacing:8,runSpacing:8,alignment:WrapAlignment.center,children:[
        _action('هفته قبل',Icons.chevron_right,()=>setState((){_todayOnly=false;_offset--;})),
        _action('این هفته',Icons.date_range,()=>setState((){_todayOnly=false;_offset=0;}),selected:!_todayOnly&&_offset==0),
        _action('امروز',Icons.today,()=>setState(()=>_todayOnly=true),selected:_todayOnly),
        _action('هفته بعد',Icons.chevron_left,()=>setState((){_todayOnly=false;_offset++;})),
      ])),
      Text(calendarDateLabel(start)+' — '+calendarDateLabel(end),textAlign:TextAlign.center),
      Padding(padding:const EdgeInsets.all(10),child:Text(_partial?'تاریخ‌های ثبت‌شده در سریال‌های اخیر؛ پوشش کامل آرشیو نیست.':'فقط تاریخ‌های ثبت‌شده در آرشیو؛ زمان پخش در فیلم کیس ممکن است متفاوت باشد.',textAlign:TextAlign.center,style:Theme.of(context).textTheme.bodySmall)),
      Expanded(child:rows.isEmpty?const FilmcaseEmpty(icon:Icons.calendar_month,title:'تاریخ انتشار ثبت نشده',detail:'برای این بازه اطلاعات قابل نمایش در عناوین دریافت‌شده وجود ندارد.'):ListView.builder(padding:const EdgeInsets.all(12),itemCount:rows.length,itemBuilder:(context,index){
        final row=rows[index];
        final label=row.date.isAfter(now)?'تاریخ اعلام‌شده':row.available?'لینک پخش موجود':'تاریخ ثبت‌شده';
        void open(){if(FamilyMode.allows(row.title))context.push('/detail/'+Uri.encodeComponent(row.title.slug!));}
        final tile=ListTile(leading:ClipRRect(borderRadius:BorderRadius.circular(8),child:SizedBox(width:48,height:64,child:CachedNetworkImage(imageUrl:row.episode.stillUrl??row.title.posterUrl??'',memCacheWidth:240,fit:BoxFit.cover,errorWidget:(_,__,___)=>const Icon(Icons.tv)))),title:Text(row.title.displayTitle),subtitle:Text([row.season.displayName,row.episode.displayLabel,label].join(' • ')),trailing:const Icon(Icons.chevron_left),onTap:TvDevice.active?null:open);
        return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          if(index==0||rows[index-1].date!=row.date)Padding(padding:const EdgeInsets.symmetric(vertical:12),child:Text(_days[row.date.weekday-1]+' • '+calendarDateLabel(row.date),style:TextStyle(fontWeight:FontWeight.bold,color:Theme.of(context).colorScheme.primary))),
          Card(child:TvDevice.active?TvFocusTile(onPressed:open,child:tile):tile),
        ]);
      })),
    ]));
  }
}
