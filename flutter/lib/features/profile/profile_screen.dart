import '../../core/ui/filmcase_ui.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../downloads/download_repository.dart';
import '../../core/models/download_models.dart';

import '../../core/di/service_locator.dart';
import '../../core/storage/auth_storage.dart';
import '../../core/theme/app_theme.dart';
import '../auth/auth_repository.dart';
import '../tv/tv_catalog.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _name;
  String? _email;
  bool _loggedIn = false;
  bool _loading = true;
  String? _birthdate;
  int _savedCount = 0;
  int _downloadCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final storage = sl<AuthStorage>();
    final repo = sl<AuthRepository>();
    if (await repo.isLoggedIn()) await repo.me();
    final token = await storage.readToken();
    final prefs = sl<SharedPreferences>();
    final downloads = sl<DownloadRepository>();
    if(!TvDevice.active) await downloads.loadPersistedAndSync();
    final raw = storage.readUserJson();
    String? name;
    String? email;
    String? birthdate;
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          name = decoded['name']?.toString();
          email = decoded['email']?.toString();
          birthdate = decoded['birthdate']?.toString();
        }
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _savedCount = (prefs.getStringList('filmcase_saved_titles') ?? []).length;
      _downloadCount = downloads.current.where((e) => e.status == DownloadStatus.completed).length;
      _loggedIn = token != null && token.isNotEmpty;
      _name = (name != null && name.isNotEmpty) ? name : null;
      _email = (email != null && email.isNotEmpty) ? email : null;
      _birthdate = (birthdate != null && birthdate.isNotEmpty) ? birthdate : null;
    });
  }

  Future<void> _pickBirthdate() async {
    final now = DateTime.now();
    final current = DateTime.tryParse(_birthdate ?? '') ?? DateTime(now.year - 20, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(1901),
      lastDate: DateTime(now.year - 1, now.month, now.day),
      helpText: 'تاریخ تولد',
    );
    if (picked == null) return;
    final iso = '${picked.year.toString().padLeft(4, '0')}-'
        '${picked.month.toString().padLeft(2, '0')}-'
        '${picked.day.toString().padLeft(2, '0')}';
    try {
      // The server needs this date before it allows ads for adults.
      await sl<AuthRepository>().saveBirthdate(iso);
      if (!mounted) return;
      setState(() => _birthdate = iso);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تاریخ تولد ذخیره شد')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(context: context, builder: (context) => AlertDialog(title: const Text('خروج از حساب؟'), actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('انصراف')), TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('خروج'))]));
    if (confirm != true) return;
    await sl<AuthRepository>().logout();
    if (!mounted) return;
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final screen = Scaffold(
      appBar: TvDevice.active ? null : AppBar(title: const Text('پروفایل')),
      body: _loading ? const FilmcaseLoading() : RefreshIndicator(onRefresh: _load, child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding:const EdgeInsets.all(20),
            decoration:BoxDecoration(color:AppColors.surface,borderRadius:BorderRadius.circular(22),border:Border.all(color:AppColors.border)),
            child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Row(children:[
                CircleAvatar(radius:30,backgroundColor:AppColors.softPrimary,child:const Icon(Icons.person,color:AppColors.primary,size:32)),
                const SizedBox(width:14),
                Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Text(_loggedIn?(_name??'کاربر فیلم کیس'):'کاربر مهمان',maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:19)),
                  const SizedBox(height:4),
                  Text(_loggedIn?(_email??'حساب کاربری'):'برای همگام‌سازی وارد حساب شوید',maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(color:AppColors.muted,fontSize:12)),
                ])),
              ]),
              if(!_loggedIn)...[const SizedBox(height:18),ElevatedButton.icon(onPressed:() async {await context.push('/auth');if(mounted)await _load();},icon:const Icon(Icons.login),label:const Text('ورود / ثبت‌نام'))],
              if(_loggedIn)...[
                const SizedBox(height:14),
                Row(children:[
                  Expanded(child:OutlinedButton.icon(onPressed:_pickBirthdate,icon:const Icon(Icons.cake_outlined,size:18),label:Text(_birthdate==null?'تاریخ تولد':'تاریخ تولد ثبت شد',style:const TextStyle(fontSize:12)))),
                  const SizedBox(width:8),
                  Expanded(child:OutlinedButton.icon(onPressed:()async{await context.push('/sync');if(mounted)await _load();},icon:const Icon(Icons.cloud_sync_outlined,size:18),label:const Text('همگام‌سازی',style:TextStyle(fontSize:12)))),
                ]),
              ],
            ]),
          ),
          const SizedBox(height:16),
          Row(children:[
            Expanded(child:_stat(Icons.bookmark_outline,'لیست تماشا',_savedCount,'/watchlist')),
            if(!TvDevice.active)...[const SizedBox(width:10),Expanded(child:_stat(Icons.download_done,'دانلود کامل',_downloadCount,'/downloads'))],
          ]),
          const SizedBox(height:24),
          if(_loggedIn&&!TvDevice.active)...[
            Card(child:ListTile(contentPadding:const EdgeInsets.all(14),leading:const Icon(Icons.tv,color:AppColors.primary,size:32),title:const Text('اتصال به تلویزیون',style:TextStyle(fontWeight:FontWeight.bold)),subtitle:const Text('ورود آسان با کد شش‌رقمی'),trailing:const Icon(Icons.chevron_left),onTap:()=>context.push('/device-link'))),
            const SizedBox(height:20),
          ],
          const Padding(padding:EdgeInsets.only(bottom:10),child:Text('کتابخانه و حساب',style:TextStyle(fontWeight:FontWeight.bold,fontSize:16))),
          Card(child:Column(children:[
            _menu(Icons.calendar_month,'تقویم انتشار سریال‌ها','/calendar'),
            _menu(Icons.update,'مرکز بروزرسانی محتوا','/updates'),
            _menu(Icons.video_library_outlined,'کتابخانه شخصی','/library'),
            _menu(Icons.history,'تاریخچه و ادامه تماشا','/history'),
            const Divider(),
            _menu(Icons.bookmark_outline,'لیست تماشا','/watchlist'),

          ])),
          const SizedBox(height:20),
          const Padding(padding:EdgeInsets.only(bottom:10),child:Text('تنظیمات و خانواده',style:TextStyle(fontWeight:FontWeight.bold,fontSize:16))),
          Card(child:Column(children:[
            _menu(Icons.settings_outlined,'تنظیمات','/settings'),
            const Divider(),
            _menu(Icons.family_restroom,'کنترل والدین','/family'),
          ])),
          if(_loggedIn)...[
            const SizedBox(height:24),
            OutlinedButton.icon(onPressed:_logout,icon:const Icon(Icons.logout,color:Colors.redAccent),label:const Text('خروج از حساب')),
          ],
                    const SizedBox(height: 24),
        ],
      )),
    );
    return TvDevice.active ? TvShell(location: '/profile', child: screen) : screen;
  }
  Widget _stat(IconData icon,String label,int value,String route)=>Card(child:InkWell(borderRadius:BorderRadius.circular(18),onTap:()async{await context.push(route);if(mounted)await _load();},child:Padding(padding:const EdgeInsets.all(14),child:Column(children:[Icon(icon,color:TvDevice.active?Colors.white:AppColors.primary),const SizedBox(height:6),Text(value.toString(),style:const TextStyle(fontSize:23,fontWeight:FontWeight.bold)),Text(label,style:const TextStyle(color:AppColors.muted,fontSize:12))]))));
  Widget _menu(IconData icon,String title,String route){Future<void> open()async{await context.push(route);if(mounted)await _load();}final tile=ListTile(leading:Icon(icon,color:TvDevice.active?Colors.white70:AppColors.primary),title:Text(title),trailing:const Icon(Icons.chevron_left,color:AppColors.muted),onTap:TvDevice.active?null:open);return TvDevice.active?TvFocusTile(onPressed:open,child:tile):tile;}
}
