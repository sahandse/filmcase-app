import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import 'device_link_api.dart';

class DeviceLinkScreen extends StatefulWidget {
  const DeviceLinkScreen({super.key});
  @override
  State<DeviceLinkScreen> createState() => _DeviceLinkScreenState();
}
class _DeviceLinkScreenState extends State<DeviceLinkScreen> {
  final _code = TextEditingController();
  final _api = DeviceLinkApi();
  bool _busy = false, _done = false;
  String? _message;
  @override
  void dispose() { _code.dispose(); super.dispose(); }
  String normalize(String s) {
    const fa = '۰۱۲۳۴۵۶۷۸۹', ar = '٠١٢٣٤٥٦٧٨٩';
    for (int i=0;i<10;i++) { s=s.replaceAll(fa[i],i.toString()).replaceAll(ar[i],i.toString()); }
    return s.trim();
  }
  Future<void> approve() async {
    final code = normalize(_code.text);
    if (_busy || _done || !RegExp(r'^\d{6}$').hasMatch(code)) { if (!_busy && !_done) setState(() => _message='کد شش‌رقمی وارد کنید'); return; }
    final ok = await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('اتصال تلویزیون'),content:const Text('فقط کدی را تأیید کنید که همین حالا روی تلویزیون خودتان نمایش داده شده است. این کار به تلویزیون اجازه ورود به حساب شما را می‌دهد.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('انصراف')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('تأیید اتصال'))]));
    if (!mounted || ok!=true) return;
    setState((){_busy=true;_message=null;});
    try {
      final result=await _api.approve(code);
      if(result['status']!='approved') throw Exception('اتصال تأیید نشد');
      if(mounted) setState((){_done=true;_message='اتصال تأیید شد. به تلویزیون برگردید.';});
    } catch(e) {if(mounted) setState(()=>_message=e.toString().replaceFirst('Exception: ',''));}
    finally {if(mounted) setState(()=>_busy=false);}
  }
  @override
  Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('اتصال به تلویزیون')),body:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(24),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:420),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Icon(_done?Icons.check_circle_outline:Icons.tv,size:80,color:AppColors.primary),
    const SizedBox(height:20),
    const Text('ورود آسان به تلویزیون',textAlign:TextAlign.center,style:TextStyle(fontSize:22,fontWeight:FontWeight.bold)),
    const SizedBox(height:12),
    const Text('کد نمایش داده شده روی تلویزیون خود را وارد کنید.',textAlign:TextAlign.center),
    const SizedBox(height:20),
    TextField(controller:_code,enabled:!_busy&&!_done,keyboardType:TextInputType.number,maxLength:6,textAlign:TextAlign.center,textDirection:TextDirection.ltr,style:const TextStyle(fontSize:28,letterSpacing:8),inputFormatters:[FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩]'))],decoration:const InputDecoration(labelText:'کد اتصال')),
    FilledButton(onPressed:_busy||_done?null:approve,child:const Text('تأیید اتصال')),
    if(_busy) const LinearProgressIndicator(),
    if(_message!=null) Padding(padding:const EdgeInsets.all(12),child:Text(_message!,textAlign:TextAlign.center)),
  ])))));
}
