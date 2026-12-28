import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/api/api_client.dart';
import '../../core/di/injection_container.dart';
import '../../core/family/family_mode.dart';
import '../../core/models/filmcase_models.dart';
import '../../core/ui/filmcase_ui.dart';
import '../../core/ui/poster_badges.dart';
import '../tv/tv_catalog.dart';
import 'genre_catalogue.dart';

class GenreArchiveScreen extends StatefulWidget {
 const GenreArchiveScreen({super.key,required this.genre,this.year=0,this.variant=''});
 final Genre genre;
 final int year;
 final String variant;
 @override
 State<GenreArchiveScreen> createState()=>_GenreArchiveScreenState();
}
class _GenreArchiveScreenState extends State<GenreArchiveScreen>{
 final service=GenreCatalogue(sl<ApiClient>());
 final items=<String,MediaTitle>{};
 final visited=<String>{};
 String? next;
 int? total;
 String type='';
 bool loading=true,failed=false;
 int generation=0;
 @override
 void initState(){super.initState();load();}
 Future<void> load({bool append=false})async{
  if(append&&(loading||next==null))return;
  final gen=append?generation:++generation;
  final url=append?next:null;
  setState((){loading=true;failed=false;if(!append){items.clear();visited.clear();next=null;total=null;}});
  try{
   final page=await service.page(widget.genre,type:type,next:url);
   if(!mounted||gen!=generation)return;
   setState((){
    if(url!=null)visited.add(url);
    total=page.total??total;
    for(final title in page.items){final id=title.slug??title.id?.toString();if(id!=null&&GenreCatalogue.matches(title,widget.genre))items[id]=title;}
    next=GenreCatalogue.nextUrl(page.nextPageUrl);
    if(visited.contains(next))next=null;
    loading=false;
   });
  }catch(_){if(mounted&&gen==generation)setState((){loading=false;failed=true;});}
 }
 @override
 Widget build(BuildContext context){
  final rows=catalogueUpdatedFirst(items.values.where((t)=>FamilyMode.allows(t)&&(widget.year==0||t.year==widget.year)&&(widget.variant.isEmpty||t.hasVariant(widget.variant))));
  return Scaffold(appBar:AppBar(title:Text(widget.genre.name),actions:[IconButton(onPressed:()=>load(),icon:const Icon(Icons.refresh),tooltip:'بروزرسانی')]),body:Column(children:[
   Wrap(spacing:8,children:[for(final option in const {'':'همه','movie':'فیلم','series':'سریال'}.entries)ChoiceChip(label:Text(option.value),selected:type==option.key,onSelected:(_){setState(()=>type=option.key);load();})]),
   Padding(padding:const EdgeInsets.all(8),child:Text(!FamilyMode.enabled.value&&widget.year==0&&widget.variant.isEmpty&&total!=null?'${rows.length} از $total عنوان':rows.length.toString()+' عنوان بارگذاری‌شده')),
   if(loading)const LinearProgressIndicator(),
   Expanded(child:rows.isEmpty&&!loading&&next==null?FilmcaseEmpty(icon:Icons.movie_outlined,title:failed?'دریافت ناموفق بود':'عنوانی در دسترس نیست',actionLabel:failed?'تلاش مجدد':null,onAction:failed?()=>load():null):GridView.builder(padding:const EdgeInsets.all(12),gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:FilmcaseLayout.posterColumns(MediaQuery.sizeOf(context).width),childAspectRatio:.59,crossAxisSpacing:10,mainAxisSpacing:12),itemCount:rows.length,itemBuilder:(context,index){
    final t=rows[index];
    void open(){if(FamilyMode.allows(t)&&t.slug!=null)context.push('/detail/'+Uri.encodeComponent(t.slug!));}
    final child=Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[Expanded(child:ClipRRect(borderRadius:BorderRadius.circular(12),child:Stack(fit:StackFit.expand,children:[CachedNetworkImage(imageUrl:t.posterUrl??'',fit:BoxFit.cover,memCacheWidth:480,errorWidget:(_,__,___)=>const Icon(Icons.movie)),PosterBadges(title:t)]))),const SizedBox(height:6),Text(t.displayTitle,maxLines:1,overflow:TextOverflow.ellipsis)]);
    return TvDevice.active?TvFocusTile(onPressed:open,child:child):InkWell(onTap:open,child:child);
   })),
   if(next!=null&&!loading)TextButton(onPressed:()=>load(append:true),child:Text(failed?'تلاش مجدد':'نمایش عناوین بیشتر')),
  ]));
 }
}

