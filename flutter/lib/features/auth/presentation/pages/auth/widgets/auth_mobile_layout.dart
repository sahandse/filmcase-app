import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/features/auth/presentation/pages/auth/controller/cubit/auth_cubit.dart';
import 'package:filmcase/features/auth/presentation/pages/auth/controller/cubit/auth_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

/// چیدمان موبایل صفحه احراز هویت.
class AuthMobileLayout extends StatefulWidget {
  const AuthMobileLayout({super.key, required this.state});

  final AuthState state;

  @override
  State<AuthMobileLayout> createState() => _AuthMobileLayoutState();
}

class _AuthMobileLayoutState extends State<AuthMobileLayout> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _form = GlobalKey<FormState>();
  final _confirm = TextEditingController();
  final _phone = TextEditingController();
  final _smsCode = TextEditingController();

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
    if (widget.state.loading || !(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final cubit = context.read<AuthCubit>();
    final ok = await cubit.submit(
      email: _email.text,
      password: _password.text,
      name: _name.text,
      confirm: _confirm.text,
    );
    if (!ok || !mounted) return;
    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go('/home');
    }
  }

  Future<void> _pickBirthdate() async {
    final now = DateTime.now();
    final current = DateTime.tryParse(widget.state.birthdate ?? '') ?? DateTime(now.year - 20, now.month, now.day);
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
    if (!mounted) return;
    context.read<AuthCubit>().setBirthdate(iso);
  }

  Future<void> _sendSms() async {
    await context.read<AuthCubit>().sendSms(_phone.text);
  }

  Future<void> _verifySms() async {
    final cubit = context.read<AuthCubit>();
    final ok = await cubit.verifySms(_phone.text, _smsCode.text);
    if (!ok || !mounted) return;
    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go('/home');
    }
  }

  Future<void> _openWebLogin() async {
    final uri = Uri.parse('https://new.filmcase.ir/login');
    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final cubit = context.read<AuthCubit>();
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
                  Center(child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppColors.softPrimary, borderRadius: BorderRadius.circular(26), border: Border.all(color: AppColors.primary.withValues(alpha: .35))), child: Image.asset('assets/images/filmcase_logo.png', width: 72, height: 72, fit: BoxFit.contain))),
                  const SizedBox(height: 16),
                  const Text(
                    'فیلم کیس',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.5),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    state.isLogin ? 'ورود به حساب کاربری' : 'ایجاد حساب جدید',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                  const SizedBox(height: 22),
                  SegmentedButton<bool>(
                    segments: const [ButtonSegment(value: true, label: Text('ورود')), ButtonSegment(value: false, label: Text('ثبت‌نام'))],
                    selected: {state.isLogin},
                    showSelectedIcon: false,
                    onSelectionChanged: state.loading ? null : (values) => cubit.setIsLogin(values.first),
                  ),
                  if (!state.isLogin) ...[
                    const SizedBox(height: 10),
                    const Text('ثبت‌نام با ایمیل انجام می‌شود و کد تأیید لازم ندارد.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 12)),
                  ],
                  const SizedBox(height: 20),
                  if (!state.isLogin) ...[
                    TextFormField(controller: _name, enabled: !state.loading, autofillHints: const [AutofillHints.name], textInputAction: TextInputAction.next, validator: (v) => (v?.trim().isEmpty ?? true) ? 'نام را وارد کنید' : null, decoration: const InputDecoration(labelText: 'نام', prefixIcon: Icon(Icons.person_outline))),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: state.loading ? null : _pickBirthdate,
                      icon: const Icon(Icons.cake_outlined),
                      label: Text(state.birthdate == null ? 'تاریخ تولد (اختیاری)' : 'تاریخ تولد: ${state.birthdate}'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: _email,
                    enabled: !state.loading,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.next,
                    validator: (v) { final value = v?.trim() ?? ''; return value.contains('@') && value.split('@').last.contains('.') ? null : 'ایمیل معتبر وارد کنید'; },
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'ایمیل', prefixIcon: Icon(Icons.email_outlined)),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    enabled: !state.loading,
                    obscureText: state.obscure,
                    autofillHints: [state.isLogin ? AutofillHints.password : AutofillHints.newPassword],
                    textInputAction: state.isLogin ? TextInputAction.done : TextInputAction.next,
                    onFieldSubmitted: (_) { if (state.isLogin) _submit(); },
                    validator: (v) => (v?.isEmpty ?? true) ? 'رمز عبور را وارد کنید' : (!state.isLogin && v!.length < 8 ? 'حداقل ۸ نویسه وارد کنید' : null),
                    decoration: InputDecoration(labelText: 'رمز عبور', prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(tooltip: 'نمایش یا پنهان کردن رمز', onPressed: () => cubit.setObscure(!state.obscure), icon: Icon(state.obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined))),
                  ),
                  if (!state.isLogin) ...[
                    const SizedBox(height: 12),
                    TextFormField(controller: _confirm, enabled: !state.loading, obscureText: state.obscure, textInputAction: TextInputAction.done, onFieldSubmitted: (_) => _submit(), validator: (v) => v == _password.text ? null : 'تکرار رمز عبور مطابقت ندارد', decoration: const InputDecoration(labelText: 'تکرار رمز عبور')),
                  ],
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: OutlinedButton.icon(onPressed: state.loading ? null : () => cubit.toggleSmsMode(), icon: const Icon(Icons.sms_outlined), label: const Text('پیامک'))),
                    const SizedBox(width: 8),
                    Expanded(child: OutlinedButton.icon(onPressed: state.loading ? null : _openWebLogin, icon: const Icon(Icons.g_mobiledata), label: const Text('گوگل'))),
                    const SizedBox(width: 8),
                    Expanded(child: OutlinedButton.icon(onPressed: state.loading ? null : _openWebLogin, icon: const Icon(Icons.send), label: const Text('تلگرام'))),
                  ]),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(onPressed: state.loading ? null : () => context.push('/device-link'), icon: const Icon(Icons.qr_code_2), label: const Text('ورود آسان به وب یا تلویزیون')),
                  if (state.smsMode) ...[
                    const SizedBox(height: 12),
                    TextFormField(controller: _phone, enabled: !state.smsLoading, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'شماره تلفن', prefixIcon: Icon(Icons.phone_outlined))),
                    const SizedBox(height: 8),
                    if (state.smsSent) TextFormField(controller: _smsCode, enabled: !state.smsLoading, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'کد ۶ رقمی', prefixIcon: Icon(Icons.password))),
                    if (state.smsFallbackCode != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('کد آزمایشی: ${state.smsFallbackCode}', style: const TextStyle(color: AppColors.muted, fontSize: 12))),
                    if (state.smsError != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(state.smsError!, style: const TextStyle(color: Colors.redAccent, fontSize: 12))),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: state.smsLoading ? null : (state.smsSent ? _verifySms : _sendSms),
                      child: state.smsLoading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black)) : Text(state.smsSent ? 'تأیید کد' : 'ارسال کد'),
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (state.error != null) ...[
                    Text(state.error!, style: const TextStyle(color: Colors.redAccent, fontSize: 13), textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                  ],
                  ElevatedButton(
                    onPressed: state.loading ? null : _submit,
                    child: state.loading
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                        : Text(state.isLogin ? 'ورود' : 'ثبت‌نام'),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: state.loading ? null : () => cubit.setIsLogin(!state.isLogin),
                    child: Text(
                      state.isLogin ? 'حساب ندارید؟ ثبت‌نام' : 'حساب دارید؟ ورود',
                      style: const TextStyle(color: AppColors.onSurface, fontSize: 13),
                    ),
                  ),
                  TextButton(
                    onPressed: state.loading ? null : () => context.go('/home'),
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
