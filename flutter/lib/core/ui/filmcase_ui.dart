import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class FilmcaseLayout {
  static int posterColumns(double width,{bool dense=false}) {
    final base=width>=1400?6:width>=840?5:width>=600?4:width>=360?3:2;
    return dense&&width>=600?base+1:base;
  }
  static Duration motion(BuildContext context,{int milliseconds=160}) =>
      MediaQuery.disableAnimationsOf(context)?Duration.zero:Duration(milliseconds:milliseconds);
}

class FilmcaseEmpty extends StatelessWidget {
  const FilmcaseEmpty({super.key,required this.icon,required this.title,this.detail,this.actionLabel,this.onAction});
  final IconData icon;
  final String title;
  final String? detail,actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context)=>Center(child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[
    Icon(icon,size:44,color:Theme.of(context).colorScheme.onSurfaceVariant),
    const SizedBox(height:12),Text(title,textAlign:TextAlign.center,style:Theme.of(context).textTheme.titleMedium),
    if(detail!=null)...[const SizedBox(height:8),Text(detail!,textAlign:TextAlign.center,style:const TextStyle(color:AppColors.muted))],
    if(onAction!=null&&actionLabel!=null)...[const SizedBox(height:12),TextButton(onPressed:onAction,child:Text(actionLabel!))],
  ])));
}

class FilmcaseLoading extends StatelessWidget {
  const FilmcaseLoading({super.key});
  @override
  Widget build(BuildContext context)=>Center(child:Semantics(label:'در حال بارگذاری',child:const Padding(padding:EdgeInsets.all(24),child:SizedBox(width:32,height:32,child:CircularProgressIndicator(strokeWidth:2.5)))));
}

class FilmcaseRetry extends StatelessWidget {
  const FilmcaseRetry({super.key,required this.onRetry,this.title='دریافت اطلاعات ناموفق بود'});
  final VoidCallback onRetry;
  final String title;
  @override
  Widget build(BuildContext context)=>FilmcaseEmpty(icon:Icons.cloud_off_outlined,title:title,detail:'اتصال اینترنت را بررسی کنید و دوباره تلاش کنید.',actionLabel:'تلاش مجدد',onAction:onRetry);
}
