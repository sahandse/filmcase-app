import '../../features/history/watch_history.dart';
import '../family/family_mode.dart';
import '../di/service_locator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import '../models/filmcase_models.dart';

/// Overlay for actual catalogue metadata; never fetches or invents values.
class PosterBadges extends StatelessWidget {
  const PosterBadges({super.key,required this.title,this.compact=false,this.bookmarkSpace=false});
  final MediaTitle title;
  final bool compact,bookmarkSpace;
  Widget _badge(String label,Color foreground,Color background)=>Container(
    padding:EdgeInsets.symmetric(horizontal:compact?4:6,vertical:3),
    decoration:BoxDecoration(color:background,borderRadius:BorderRadius.circular(6)),
    child:Text(label,maxLines:1,softWrap:false,style:TextStyle(fontSize:compact?10:11,fontWeight:FontWeight.w700,color:foreground,height:1.3)),
  );
  @override
  Widget build(BuildContext context){
    final rating=title.imdbRating ?? title.rating;
    final year=title.year;
    final dub=title.hasVariant('dub'),sub=title.hasVariant('sub');
    return IgnorePointer(child:LayoutBuilder(builder:(context,box){
      final narrow=box.maxWidth<112;
      return Stack(children:[
        if(!FamilyMode.enabled.value&&title.slug!=null&&sl.isRegistered<SharedPreferences>())Positioned(bottom:0,left:0,right:0,child:ValueListenableBuilder<int>(valueListenable:WatchHistory.revision,builder:(context,_,__){
          final entries=WatchHistory.read(sl<SharedPreferences>()).where((e)=>e['slug']==title.slug&&e['completed']!=true);
          final progress=entries.isEmpty?0.0:WatchHistory.progress(entries.first);
          return progress>0?LinearProgressIndicator(value:progress,minHeight:3,backgroundColor:Colors.black54,valueColor:const AlwaysStoppedAnimation(Color(0xFFFF8A00))):const SizedBox.shrink();
        })),
        if(year!=null&&year>0)Positioned(top:5,left:5,child:_badge(year.toString(),Colors.white,const Color(0xED111111))),
        if(rating!=null&&rating.isFinite&&rating>0&&rating<=10)Positioned(top:narrow&&year!=null?29:5,right:5,child:_badge((narrow||title.imdbRating==null?'★ ':'IMDb ')+rating.toStringAsFixed(1),const Color(0xFFF5C518),const Color(0xED111111))),
        if(dub||sub)Positioned(bottom:5,right:5,left:bookmarkSpace?46:5,child:Align(alignment:Alignment.bottomRight,child:Wrap(direction:Axis.horizontal,alignment:WrapAlignment.end,spacing:4,runSpacing:4,children:[
          if(dub)_badge('دوبله',const Color(0xFFB5F5CC),const Color(0xF0174229)),
          if(sub)_badge('زیرنویس',const Color(0xFFC9E5FF),const Color(0xF0183454)),
        ]))),
      ]);
    }));
  }
}
