import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_constants.dart';
import '../../core/di/service_locator.dart';
import '../../core/models/filmcase_models.dart';

Future<AppConfig> loadReleaseConfig() async {
  final response=await sl<ApiClient>().getRaw(ApiConstants.endpointAppConfig);
  if(!response.isSuccessful)throw StateError('Config unavailable');
  final decoded=jsonDecode(response.rawBody);
  if(decoded is! Map)throw const FormatException('Config');
  final data=decoded['data'] is Map?decoded['data'] as Map:decoded;
  return AppConfig.fromJson(Map<String,dynamic>.from(data));
}

Uri? validReleaseLink(String? raw){
  final uri=Uri.tryParse(raw?.trim()??'');
  return uri!=null&&uri.scheme=='https'&&uri.host.isNotEmpty&&uri.userInfo.isEmpty?uri:null;
}

Future<void> openReleaseLink(BuildContext context,String? raw)async{
  final uri=validReleaseLink(raw);
  try{
    if(uri!=null&&await launchUrl(uri,mode:LaunchMode.externalApplication))return;
  }catch(_){}
  if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('این پیوند در دسترس نیست یا هنوز در پنل تنظیم نشده است.')));
}

Future<void> showPlaybackReport(BuildContext context,String? title,String? slug)async{
  final message=['گزارش مشکل پخش فیلم کیس',if(title!=null)title,if(slug!=null)'شناسه: $slug','نسخه: ${ApiConstants.appVersion}'].join('\n');
  final choice=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
    title:const Text('گزارش مشکل پخش'),
    content:Text('$message\n\nاطلاعات بدون آدرس پخش یا اطلاعات حساب کپی می‌شود. در صفحه پشتیبانی مشکل را ارسال کنید.'),
    actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('انصراف')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('کپی و ادامه'))],
  ));
  if(choice!=true||!context.mounted)return;
  await Clipboard.setData(ClipboardData(text:message));
  if(!context.mounted)return;
  String? target;
  try{final config=await loadReleaseConfig();target=config.reportUrl??config.supportUrl;}catch(_){}
  if(!context.mounted)return;
  if(validReleaseLink(target)!=null){await openReleaseLink(context,target);return;}
  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('گزارش کپی شد؛ مسیر ارسال گزارش هنوز در پنل تعریف نشده است.')));
}
