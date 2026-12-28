import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_constants.dart';
import '../../core/di/injection_container.dart';
import '../../core/family/family_mode.dart';
import '../../core/models/filmcase_models.dart';
import '../../core/ui/filmcase_ui.dart';
import '../tv/tv_catalog.dart';

class ContentUpdatesScreen extends StatefulWidget {
 const ContentUpdatesScreen({super.key});
 @override
 State<ContentUpdatesScreen> createState()=>_ContentUpdatesScreenState();
}
class _ContentUpdatesScreenState extends State<ContentUpdatesScreen>{
 List<MediaTitle> _rows=[];
 bool _loading=true,_failed=false;
 String _type='';
 int _generation=0;
 @override
 void initState(){super.initState();_load();}
 @override
 void dispose(){++_generation;super.dispose();}
 Future<void> _load()async{
  if(FamilyMode.enabled.value)return;
  final gen=++_generation;
  setState((){_loading=true;_failed=false;});
  try{
   final api=sl<ApiClient>();
   final response=await api.getRaw(ApiConstants.endpointHome);
   if(!response.isSuccessful)throw StateError('home');
   final feed=HomeFeed.fromJson(jsonDecode(response.rawBody));
   final all=<MediaTitle>[...feed.banners,...feed.sections.expand((s)=>s.items)];
   // Use actual catalogue update timestamps; never infer a new audio track from presence alone.
   final rows=recentlyUpdatedTitles(all.where(FamilyMode.allows),limit:100);
   if(!mounted||gen!=_generation||FamilyMode.enabled.value)return;
   setState((){_rows=rows;_loading=false;});
  }catch(_){if(mounted&&gen==_generation)setState((){_loading=false;_failed=true;});}
 }
 @override
 Widget build(BuildContext context){
  if(FamilyMode.enabled.value)return const Scaffold(body:Center(child:Text('در حالت کودک در دسترس نیست')));
  final rows=_rows.where((t)=>FamilyMode.allows(t)&&(_type.isEmpty||t.type==_type)).toList();
  return Scaffold(appBar:AppBar(title:const Text('مرکز بروزرسانی'),actions:[IconButton(tooltip:'بروزرسانی',onPressed:_loading?null:_load,icon:const Icon(Icons.refresh))]),body:_loading?const FilmcaseLoading():_failed?FilmcaseRetry(onRetry:_load):Column(children:[
   Padding(padding:const EdgeInsets.all(12),child:Wrap(spacing:8,children:[for(final option in const {'':'همه','movie':'فیلم','series':'سریال'}.entries)ChoiceChip(label:Text(option.value),selected:_type==option.key,onSelected:(_)=>setState(()=>_type=option.key))])),
   const Padding(padding:EdgeInsets.symmetric(horizontal:16),child:Text('آخرین تاریخ تغییر عناوین دریافت‌شده از خانه؛ نوع تغییر فقط در صورت اعلام سرور مشخص است.',textAlign:TextAlign.center)),
   Expanded(child:rows.isEmpty?const FilmcaseEmpty(icon:Icons.update,title:'بروزرسانی ثبت نشده'):ListView.builder(padding:const EdgeInsets.all(12),itemCount:rows.length,itemBuilder:(context,index){
    final t=rows[index];
    final date=t.updatedAt!.toLocal().toString().split('.').first;
    void open(){if(FamilyMode.allows(t)&&t.slug!=null)context.push('/detail/'+Uri.encodeComponent(t.slug!));}
    final tile=ListTile(leading:ClipRRect(borderRadius:BorderRadius.circular(8),child:SizedBox(width:44,height:64,child:CachedNetworkImage(imageUrl:t.posterUrl??'',memCacheWidth:240,fit:BoxFit.cover,errorWidget:(_,__,___)=>const Icon(Icons.movie_outlined)))),title:Text(t.displayTitle),subtitle:Text('آخرین تغییر: '+date),trailing:const Icon(Icons.chevron_left),onTap:TvDevice.active?null:open);
    return Card(child:TvDevice.active?TvFocusTile(onPressed:open,child:tile):tile);
   })),
  ]));
 }
}
