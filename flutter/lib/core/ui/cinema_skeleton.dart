import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Static placeholders reserve space without animated shimmer or fake titles.
class CinemaSkeleton extends StatelessWidget {
  const CinemaSkeleton({super.key});
  @override
  Widget build(BuildContext context)=>Semantics(label:'در حال دریافت اطلاعات',child:ExcludeSemantics(child:SafeArea(child:ListView(padding:const EdgeInsets.all(16),children:[
    Container(height:36,width:120,alignment:Alignment.centerRight,child:const LinearProgressIndicator()),
    const SizedBox(height:16),
    Container(height:240,decoration:BoxDecoration(color:AppColors.surface,borderRadius:BorderRadius.circular(20))),
    for(int row=0;row<2;row++)...[
      const SizedBox(height:24),
      Align(alignment:Alignment.centerRight,child:Container(width:110,height:14,color:AppColors.border)),
      const SizedBox(height:12),
      Row(children:[for(int i=0;i<3;i++)Expanded(child:Padding(padding:const EdgeInsets.all(4),child:AspectRatio(aspectRatio:2/3,child:DecoratedBox(decoration:BoxDecoration(color:AppColors.surface,borderRadius:BorderRadius.circular(14))))))]),
    ],
  ]))));
}
