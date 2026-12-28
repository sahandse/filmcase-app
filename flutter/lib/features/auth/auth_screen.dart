import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/di/injection_container.dart';
import '../../core/theme/app_theme.dart';
import 'auth_repository.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _form = GlobalKey<FormState>();
  final _confirm = TextEditingController();
  final _phone = TextEditingController();
  final _smsCode = TextEditingController();
  bool _obscure = true;
  bool _isLogin = true;
  String? _birthdate;
  bool _loading = false;
  bool _smsMode = false;
  bool _smsLoading = false;
  bool _smsSent = false;
  String? _smsError;
  String? _smsFallbackCode;
  String? _error;

  late final AuthRepository _repo = sl<AuthRepository>();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    _confirm.dispose();
    _phone.dispose();
    _smsCode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_isLogin) {
        await _repo.login(_email.text.trim(), _password.text);
      } else {
        await _repo.register(_name.text.trim(), _email.text.trim(), _password.text, birthdate: _birthdate);
      }
      if (!mounted) return;
      if (context.canPop()) {
        context.pop(true);
      } else {
        context.go('/home');
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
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
    setState(() => _birthdate = iso);
  }

  Future<void> _sendSms() async {
    if (_smsLoading) return;
    final phone = _phone.text.trim();
    if (phone.isEmpty) { setState(() => _smsError = 'شماره تلفن را وارد کنید'); return; }
    setState(() { _smsLoading = true; _smsError = null; _smsFallbackCode = null; });
    try {
      final code = await _repo.startSms(phone);
      if (!mounted) return;
      setState(() { _smsSent = true; _smsFallbackCode = code.isEmpty ? null : code; });
    } catch (e) {
      if (mounted) setState(() => _smsError = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _smsLoading = false);
    }
  }

  Future<void> _verifySms() async {
    if (_smsLoading) return;
    setState(() { _smsLoading = true; _smsError = null; });
    try {
      await _repo.verifySms(_phone.text.trim(), _smsCode.text.trim());
      if (!mounted) return;
      if (context.canPop()) { context.pop(true); } else { context.go('/home'); }
    } catch (e) {
      if (mounted) setState(() => _smsError = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _smsLoading = false);
    }
  }

  Future<void> _openWebLogin() async {
    final uri = Uri.parse('https://new.filmcase.ir/login');
    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Form(key: _form, child: AutofillGroup(child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child:Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:AppColors.softPrimary,borderRadius:BorderRadius.circular(26),border:Border.all(color:AppColors.primary.withValues(alpha:.35))),child:Image.asset('assets/images/filmcase_logo.png',width:72,height:72,fit:BoxFit.contain))),
                  const SizedBox(height: 16),
                  const Text(
                    'فیلم کیس',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.5),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isLogin ? 'ورود به حساب کاربری' : 'ایجاد حساب جدید',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                  const SizedBox(height: 22),
                  SegmentedButton<bool>(segments:const [ButtonSegment(value:true,label:Text('ورود')),ButtonSegment(value:false,label:Text('ثبت‌نام'))],selected:{_isLogin},showSelectedIcon:false,onSelectionChanged:_loading?null:(values)=>setState((){_isLogin=values.first;_error=null;_password.clear();_confirm.clear();})),
                  if (!_isLogin) ...[
                    const SizedBox(height: 10),
                    const Text('ثبت‌نام با ایمیل انجام می‌شود و کد تأیید لازم ندارد.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 12)),
                  ],
                  const SizedBox(height:20),
                  if (!_isLogin) ...[
                    TextFormField(controller: _name, enabled: !_loading, autofillHints: const [AutofillHints.name], textInputAction: TextInputAction.next, validator: (v) => (v?.trim().isEmpty ?? true) ? 'نام را وارد کنید' : null, decoration: const InputDecoration(labelText: 'نام', prefixIcon: Icon(Icons.person_outline))),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _loading ? null : _pickBirthdate,
                      icon: const Icon(Icons.cake_outlined),
                      label: Text(_birthdate == null ? 'تاریخ تولد (اختیاری)' : 'تاریخ تولد: $_birthdate'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: _email,
                    enabled: !_loading,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.next,
                    validator: (v) { final value = v?.trim() ?? ''; return value.contains('@') && value.split('@').last.contains('.') ? null : 'ایمیل معتبر وارد کنید'; },
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'ایمیل', prefixIcon: Icon(Icons.email_outlined)),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    enabled: !_loading,
                    obscureText: _obscure,
                    autofillHints: [_isLogin ? AutofillHints.password : AutofillHints.newPassword],
                    textInputAction: _isLogin ? TextInputAction.done : TextInputAction.next,
                    onFieldSubmitted: (_) { if (_isLogin) _submit(); },
                    validator: (v) => (v?.isEmpty ?? true) ? 'رمز عبور را وارد کنید' : (!_isLogin && v!.length < 8 ? 'حداقل ۸ نویسه وارد کنید' : null),
                    decoration: InputDecoration(labelText: 'رمز عبور', prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(tooltip: 'نمایش یا پنهان کردن رمز', onPressed: () => setState(() => _obscure = !_obscure), icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined))),
                  ),
                  if (!_isLogin) ...[
                    const SizedBox(height: 12),
                    TextFormField(controller: _confirm, enabled: !_loading, obscureText: _obscure, textInputAction: TextInputAction.done, onFieldSubmitted: (_) => _submit(), validator: (v) => v == _password.text ? null : 'تکرار رمز عبور مطابقت ندارد', decoration: const InputDecoration(labelText: 'تکرار رمز عبور')),
                  ],
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: OutlinedButton.icon(onPressed: _loading ? null : () => setState(() { _smsMode = !_smsMode; _smsError = null; }), icon: const Icon(Icons.sms_outlined), label: const Text('پیامک'))),
                    const SizedBox(width: 8),
                    Expanded(child: OutlinedButton.icon(onPressed: _loading ? null : _openWebLogin, icon: const Icon(Icons.g_mobiledata), label: const Text('گوگل'))),
                    const SizedBox(width: 8),
                    Expanded(child: OutlinedButton.icon(onPressed: _loading ? null : _openWebLogin, icon: const Icon(Icons.send), label: const Text('تلگرام'))),
                  ]),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(onPressed: _loading ? null : () => context.push('/device-link'), icon: const Icon(Icons.qr_code_2), label: const Text('ورود آسان به وب یا تلویزیون')),
                  if (_smsMode) ...[
                    const SizedBox(height: 12),
                    TextFormField(controller: _phone, enabled: !_smsLoading, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'شماره تلفن', prefixIcon: Icon(Icons.phone_outlined))),
                    const SizedBox(height: 8),
                    if (_smsSent) TextFormField(controller: _smsCode, enabled: !_smsLoading, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'کد ۶ رقمی', prefixIcon: Icon(Icons.password))),
                    if (_smsFallbackCode != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('کد آزمایشی: $_smsFallbackCode', style: const TextStyle(color: AppColors.muted, fontSize: 12))),
                    if (_smsError != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_smsError!, style: const TextStyle(color: Colors.redAccent, fontSize: 12))),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: _smsLoading ? null : (_smsSent ? _verifySms : _sendSms),
                      child: _smsLoading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black)) : Text(_smsSent ? 'تأیید کد' : 'ارسال کد'),
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (_error != null) ...[
                    Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 13), textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                  ],
                  ElevatedButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                        : Text(_isLogin ? 'ورود' : 'ثبت‌نام'),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: _loading ? null : () => setState(() { _isLogin = !_isLogin; _error = null; _password.clear(); _confirm.clear(); }),
                    child: Text(
                      _isLogin ? 'حساب ندارید؟ ثبت‌نام' : 'حساب دارید؟ ورود',
                      style: const TextStyle(color: AppColors.onSurface, fontSize: 13),
                    ),
                  ),
                  TextButton(
                    onPressed: _loading ? null : () => context.go('/home'),
                    child: const Text(
                      'ادامه به عنوان مهمان',
                      style: TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                  ),
                ],
              ))),
            ),
          ),
        ),
      ),
    );
  }
}
