import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../core/di/injection_container.dart';
import '../../core/theme/app_theme.dart';
import '../auth/auth_repository.dart';
import 'device_link_api.dart';

/// Reads the six digit code from the QR content. Accepts the approve URL
/// (`...?code=123456`) or a plain six digit code.
String? extractDeviceCode(String raw) {
  var text = raw.trim();
  const fa = '۰۱۲۳۴۵۶۷۸۹', ar = '٠١٢٣٤٥٦٧٨٩';
  for (var i = 0; i < 10; i++) {
    text = text.replaceAll(fa[i], '$i').replaceAll(ar[i], '$i');
  }
  final match = RegExp(r'[?&/]code=(\d{6})').firstMatch(text) ?? RegExp(r'^(\d{6})$').firstMatch(text);
  return match?.group(1);
}

class DeviceLinkScreen extends StatefulWidget {
  const DeviceLinkScreen({super.key});
  @override
  State<DeviceLinkScreen> createState() => _DeviceLinkScreenState();
}
class _DeviceLinkScreenState extends State<DeviceLinkScreen> {
  final _code = TextEditingController();
  final _api = DeviceLinkApi();
  bool _busy = false, _done = false, _checking = true, _loggedIn = false;
  String? _message;
  @override
  void initState() { super.initState(); _checkLogin(); }
  @override
  void dispose() { _code.dispose(); super.dispose(); }
  Future<void> _checkLogin() async {
    final logged = await sl<AuthRepository>().isLoggedIn();
    if (!mounted) return;
    setState(() { _loggedIn = logged; _checking = false; });
  }
  String normalize(String s) {
    const fa = '۰۱۲۳۴۵۶۷۸۹', ar = '٠١٢٣٤٥٦٧٨٩';
    for (int i=0;i<10;i++) { s=s.replaceAll(fa[i],i.toString()).replaceAll(ar[i],i.toString()); }
    return s.trim();
  }
  Future<void> _loginFirst() async {
    await context.push('/auth');
    if (!mounted) return;
    setState(() => _checking = true);
    await _checkLogin();
  }
  Future<void> _openScanner() async {
    if (_busy || _done) return;
    String? detected;
    final code = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(ctx).height * .62,
          child: Column(children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Text('QR صفحه وب یا تلویزیون را داخل کادر قرار دهید', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: MobileScanner(
                  onDetect: (capture) {
                    if (detected != null) return;
                    for (final barcode in capture.barcodes) {
                      final raw = barcode.rawValue;
                      if (raw == null || raw.isEmpty) continue;
                      final found = extractDeviceCode(raw);
                      if (found != null) {
                        detected = found;
                        Navigator.pop(ctx, found);
                        return;
                      }
                    }
                  },
                ),
              ),
            ),
          ]),
        ),
      ),
    );
    if (!mounted || code == null) return;
    _code.text = code;
    await approve(code);
  }
  Future<void> approve([String? rawCode]) async {
    if (_busy || _done) return;
    if (!_loggedIn) { setState(() => _message = 'ابتدا وارد حساب خود شوید'); return; }
    final code = normalize(rawCode ?? _code.text);
    if (!RegExp(r'^\d{6}$').hasMatch(code)) { setState(() => _message='کد شش‌رقمی وارد کنید'); return; }
    final ok = await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('تأیید ورود'),content:const Text('فقط کدی را تأیید کنید که همین حالا روی وب‌سایت یا تلویزیون خودتان نمایش داده شده است. این کار به آن دستگاه اجازه ورود به حساب شما را می‌دهد.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('انصراف')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('تأیید اتصال'))]));
    if (!mounted || ok!=true) return;
    setState((){_busy=true;_message=null;});
    try {
      final result=await _api.approve(code);
      if(result['status']!='approved') throw Exception('اتصال تأیید نشد');
      if(mounted) setState((){_done=true;_message='ورود تأیید شد. به وب‌سایت یا تلویزیون برگردید.';});
    } catch(e) {if(mounted) setState(()=>_message=e.toString().replaceFirst('Exception: ',''));}
    finally {if(mounted) setState(()=>_busy=false);}
  }
  Widget _codeForm() => Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    FilledButton.icon(
      onPressed:_busy||_done?null:_openScanner,
      style:FilledButton.styleFrom(minimumSize:const Size(0,52)),
      icon:const Icon(Icons.qr_code_scanner),
      label:const Text('اسکن QR با دوربین'),
    ),
    const Padding(padding:EdgeInsets.symmetric(vertical:14),child:Row(children:[Expanded(child:Divider()),Padding(padding:EdgeInsets.symmetric(horizontal:10),child:Text('یا کد شش‌رقمی',style:TextStyle(color:AppColors.muted))),Expanded(child:Divider())])),
    TextField(controller:_code,enabled:!_busy&&!_done,keyboardType:TextInputType.number,maxLength:6,textAlign:TextAlign.center,textDirection:TextDirection.ltr,style:const TextStyle(fontSize:28,letterSpacing:8),inputFormatters:[FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩]'))],decoration:const InputDecoration(labelText:'کد اتصال'),onSubmitted:(value)=>approve(value)),
    FilledButton(onPressed:_busy||_done?null:()=>approve(),child:const Text('تأیید اتصال')),
    if(_busy) const LinearProgressIndicator(),
    if(_message!=null) Padding(padding:const EdgeInsets.all(12),child:Text(_message!,textAlign:TextAlign.center)),
  ]);
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('ورود آسان')),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(_done ? Icons.check_circle_outline : Icons.qr_code_2, size: 56, color: AppColors.primary),
                      const SizedBox(height: 14),
                      const Text('ورود آسان به وب و تلویزیون', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      const Text('QR وب یا تلویزیون را اسکن کنید یا کد شش‌رقمی را وارد کنید.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 13)),
                      const SizedBox(height: 20),
                      if (_checking)
                        const Center(child: CircularProgressIndicator())
                      else if (!_loggedIn) ...[
                        const Text('ابتدا در همین برنامه وارد حساب خود شوید.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
                        const SizedBox(height: 14),
                        FilledButton.icon(onPressed: _loginFirst, icon: const Icon(Icons.login), label: const Text('ورود / ثبت‌نام')),
                        if (_message != null) Padding(padding: const EdgeInsets.all(12), child: Text(_message!, textAlign: TextAlign.center)),
                      ] else
                        _codeForm(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
