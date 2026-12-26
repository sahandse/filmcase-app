import '../../core/ui/filmcase_ui.dart';
import '../../core/api/api_constants.dart';
import '../../core/models/filmcase_models.dart';
import 'release_links.dart';
import 'support_dialogs.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';

import '../../core/notifications/new_episodes_notifier.dart';
import '../../core/theme/app_theme.dart';
import '../tv/tv_catalog.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppConfig? _config;
  bool _configLoading=false;
  bool _notifications = true;
  bool _loading = true;
  bool _wifiOnly = false;
  String _quality = 'ask';
  static const qualities = {'ask': 'انتخاب هنگام پخش', '480': '480p', '720': '720p', '1080': '1080p', '2160': '4K'};

  @override
  void initState() {
    super.initState();
    _load();
    if(!TvDevice.active)_loadConfig();
  }

  Future<void> _loadConfig() async {
    if(_configLoading)return;
    setState(()=>_configLoading=true);
    try{final value=await loadReleaseConfig();if(mounted)setState(()=>_config=value);}
    catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('دریافت تنظیمات سایت ناموفق بود')));}
    finally{if(mounted)setState(()=>_configLoading=false);}
  }
  Widget _link(String title,IconData icon,String? url)=>ListTile(
    leading:Icon(icon),title:Text(title),enabled:validReleaseLink(url)!=null,
    subtitle:validReleaseLink(url)==null?const Text('هنوز در پنل تعریف نشده'):null,
    trailing:const Icon(Icons.open_in_new,size:18),onTap:()=>openReleaseLink(context,url));
  Future<void> _checkUpdate() async {
    await _loadConfig();
    if(!mounted)return;
    final config=_config;
    if(config==null)return;
    if(config.latestVersion!=null&&appVersionIsOlder(ApiConstants.appVersion,config.latestVersion!)){
      await openReleaseLink(context,config.updateUrl??config.apkUrl);
    }else{
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(config.latestVersion==null?'نسخه جدید در پاسخ سایت مشخص نشده است':'نسخه فعلی به‌روز است')));
    }
  }
  Future<void> _load() async {
    final v = await NewEpisodesNotifier.isEnabled();
    final prefs = await SharedPreferences.getInstance();
    final quality = prefs.getString('filmcase_default_quality') ?? 'ask';
    if (mounted) setState(() { _notifications = v; _wifiOnly = prefs.getBool('filmcase_wifi_only') ?? false; _quality = qualities.containsKey(quality) ? quality : 'ask'; _loading = false; });
  }

  Future<void> _toggle(bool value) async {
    if (value) {
      final status = await Permission.notification.request();
      if (!status.isGranted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('اجازه اعلان داده نشد')),
          );
        }
        return;
      }
    }
    await NewEpisodesNotifier.setEnabled(value);
    if (mounted) setState(() => _notifications = value);
  }

  Widget _heading(String label)=>Padding(padding:const EdgeInsets.fromLTRB(2,20,2,10),child:Text(label,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:16)));
  @override
  Widget build(BuildContext context) {
    final tv=TvDevice.active;
    const accent = AppColors.primary;
    return Scaffold(
      appBar:AppBar(title:const Text('تنظیمات')),
      body:_loading?const FilmcaseLoading():ListView(padding:const EdgeInsets.all(16),children:[
        _heading(tv?'پخش':'پخش و دانلود'),
        Card(child:Column(children:[
          ListTile(leading:Icon(Icons.high_quality_outlined,color:accent),title:const Text('کیفیت پیش‌فرض پخش'),subtitle:Text(qualities[_quality]??qualities['ask']!),trailing:const Icon(Icons.chevron_left),onTap:()async{
            final value=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:const Text('کیفیت پخش'),scrollable:true,content:Column(mainAxisSize:MainAxisSize.min,children:[for(final option in qualities.entries)ListTile(title:Text(option.value),trailing:option.key==_quality?Icon(Icons.check_circle,color:accent):null,onTap:()=>Navigator.pop(ctx,option.key))])));
            if(value==null||!mounted)return;
            final prefs=await SharedPreferences.getInstance();
            if(await prefs.setString('filmcase_default_quality',value)&&mounted)setState(()=>_quality=value);
          }),
          if(!tv)...[
            const Divider(),
            SwitchListTile(secondary:Icon(Icons.wifi,color:accent),title:const Text('دانلود فقط با Wi-Fi'),subtitle:const Text('برای دانلودهای جدید'),value:_wifiOnly,onChanged:(value)async{final prefs=await SharedPreferences.getInstance();if(await prefs.setBool('filmcase_wifi_only',value)&&mounted)setState(()=>_wifiOnly=value);}),
          ],
        ])),
        _heading('اعلان‌ها'),
        Card(child:SwitchListTile(secondary:Icon(Icons.notifications_outlined,color:accent),title:const Text('اعلان قسمت‌های جدید'),subtitle:Text(_notifications?'روشن':'خاموش'),value:_notifications,onChanged:_toggle)),
        _heading('حریم خصوصی و کتابخانه'),
        Card(child:Column(children:[
          ListTile(leading:Icon(Icons.family_restroom,color:accent),title:const Text('کنترل والدین'),trailing:const Icon(Icons.chevron_left),onTap:()=>context.push('/family')),
          const Divider(),
          ListTile(leading:Icon(Icons.history,color:accent),title:const Text('تاریخچه تماشا'),trailing:const Icon(Icons.chevron_left),onTap:()=>context.push('/history')),
          const Divider(),
          ListTile(leading:Icon(Icons.bookmark_outline,color:accent),title:const Text('لیست تماشا'),trailing:const Icon(Icons.chevron_left),onTap:()=>context.push('/watchlist')),
          const Divider(),
          ListTile(leading:Icon(Icons.video_library_outlined,color:accent),title:const Text('کتابخانه شخصی'),trailing:const Icon(Icons.chevron_left),onTap:()=>context.push('/library')),
          const Divider(),
          ListTile(leading:Icon(Icons.person_outline_rounded,color:accent),title:const Text('حساب کاربری'),trailing:const Icon(Icons.chevron_left),onTap:()=>context.push('/profile')),
          if(!tv)...[const Divider(),ListTile(leading:Icon(Icons.download_outlined,color:accent),title:const Text('مدیریت دانلودها'),trailing:const Icon(Icons.chevron_left),onTap:()=>context.go('/downloads'))],
        ])),
        if(!tv)...[
          _heading('پشتیبانی و درباره برنامه'),
          Card(child:Column(children:[
            ListTile(leading:const Icon(Icons.update),title:const Text('بررسی به‌روزرسانی'),subtitle:Text('نسخه ${ApiConstants.appVersion}'),onTap:_configLoading?null:_checkUpdate),
            ListTile(leading:const Icon(Icons.support_agent),title:const Text('پشتیبانی و تیکت'),subtitle:const Text('ارسال پیام و پیگیری پاسخ'),trailing:const Icon(Icons.chevron_left),onTap:()=>context.push('/support')),
            if(validReleaseLink(_config?.supportUrl)!=null)_link('صفحه پشتیبانی در سایت',Icons.open_in_new,_config?.supportUrl),
            ListTile(leading:const Icon(Icons.movie_filter_outlined,color:accent),title:const Text('درخواست فیلم و سریال'),subtitle:const Text('به ما بگویید چه عنوانی اضافه شود'),trailing:const Icon(Icons.chevron_left),onTap:()=>context.push('/request-title')),
            ListTile(leading:const Icon(Icons.groups_outlined,color:accent),title:const Text('بازیگران و هنرمندان'),subtitle:const Text('فهرست بازیگران و آثارشان'),trailing:const Icon(Icons.chevron_left),onTap:()=>context.push('/actors')),
            if(validReleaseLink(_config?.requestUrl)!=null)_link('درخواست در سایت',Icons.open_in_new,_config?.requestUrl),
            _link('گزارش مشکل',Icons.report_outlined,_config?.reportUrl),
            _link('حریم خصوصی',Icons.privacy_tip_outlined,_config?.privacyUrl),
            if(validReleaseLink(_config?.termsUrl)!=null)
              _link('قوانین استفاده',Icons.description_outlined,_config?.termsUrl)
            else
              ListTile(leading:const Icon(Icons.description_outlined),title:const Text('قوانین استفاده'),trailing:const Icon(Icons.chevron_left),onTap:()=>showUsageTerms(context)),
            _link('حذف حساب کاربری',Icons.person_remove_outlined,_config?.deleteAccountUrl),
            ListTile(leading:const Icon(Icons.language),title:const Text('وب‌سایت فیلم کیس'),onTap:()=>openReleaseLink(context,ApiConstants.baseHost)),
            ListTile(leading:const Icon(Icons.help_outline),title:const Text('راهنما و پرسش‌های متداول'),trailing:const Icon(Icons.chevron_left),onTap:()=>showHelpFaq(context)),
            ListTile(leading:const Icon(Icons.download_outlined),title:const Text('دانلود برنامه تندرو'),subtitle:const Text('برای دانلود سریع‌تر و پخش با تندرو'),trailing:const Icon(Icons.open_in_new,size:18),onTap:()=>openReleaseLink(context,'https://cafebazaar.ir/app/?id=ir.tondro.app')),
            if(validReleaseLink(_config?.bazaarUrl)!=null)_link('به‌روزرسانی از بازار',Icons.shop_outlined,_config?.bazaarUrl),
            if(validReleaseLink(_config?.myketUrl)!=null)_link('به‌روزرسانی از مایکت',Icons.shop_outlined,_config?.myketUrl),
          ])),
        ],
        const SizedBox(height:30),
        Center(child:Image.asset('assets/images/filmcase_logo.png',width:40,height:40,fit:BoxFit.contain)),
        const SizedBox(height:8),
        const Text('فیلم کیس',textAlign:TextAlign.center,style:TextStyle(color:AppColors.muted)),
        const SizedBox(height:24),
      ]),
    );
  }
}

