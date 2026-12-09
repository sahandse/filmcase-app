import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/di/service_locator.dart';
import '../auth/auth_repository.dart';
import 'tv_catalog.dart';

class TvAuthScreen extends StatefulWidget {
  const TvAuthScreen({super.key});
  @override
  State<TvAuthScreen> createState() => _TvAuthScreenState();
}

class _TvAuthScreenState extends State<TvAuthScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final loginFocus = FocusNode();
  final emailFocus = FocusNode();
  final passwordFocus = FocusNode();
  int field = 0;
  bool keyboard = true, numeric = false, shift = false, busy = false;
  String? error;

  @override
  void dispose() {
    email.dispose(); password.dispose(); loginFocus.dispose(); emailFocus.dispose(); passwordFocus.dispose();
    super.dispose();
  }

  TextEditingController get target => field == 0 ? email : password;
  void insert(String value) {
    if (busy) return;
    if (target.text.length >= 256) return;
    setState(() { target.text += value; shift = false; error = null; });
  }
  void erase() {
    if (busy || target.text.isEmpty) return;
    setState(() { target.text = target.text.substring(0, target.text.length - 1); });
  }
  Future<void> login() async {
    if (busy) return;
    final address = email.text.trim();
    if (!address.contains('@') || !address.split('@').last.contains('.') || password.text.isEmpty) {
      setState(() => error = 'ایمیل معتبر و رمز عبور را وارد کنید.');
      return;
    }
    setState(() { busy = true; error = null; keyboard = false; });
    try {
      await sl<AuthRepository>().login(address, password.text);
      password.clear();
      if (!mounted) return;
      if (context.canPop()) { context.pop(true); } else { context.go('/home'); }
    } catch (_) {
      if (mounted) setState(() => error = 'ورود ناموفق بود. اطلاعات حساب و اتصال اینترنت را بررسی کنید.');
    } finally { if (mounted) setState(() => busy = false); }
  }

  Widget input(int index, String hint, FocusNode focus) {
    final active = field == index && keyboard;
    final value = index == 0 ? email.text : List.filled(password.text.length, '•').join();
    return Padding(padding: const EdgeInsets.only(bottom: 12), child: OutlinedButton(
      focusNode: focus,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(double.infinity, 54),
        backgroundColor: const Color(0xFF101010),
        side: BorderSide(color: active ? const Color(0xFF5664B5) : const Color(0xFF30343E), width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      onPressed: busy ? null : () => setState(() { field = index; keyboard = true; }),
      child: Align(alignment: Alignment.centerRight, child: Text(value.isEmpty ? hint : value, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: value.isEmpty ? Colors.white60 : Colors.white))),
    ));
  }

  Widget key(String label, VoidCallback action, {int flex = 1, bool first = false}) => Expanded(flex: flex, child: Padding(padding: const EdgeInsets.all(3), child: TvFocusTile(
    autofocus: first,
    fill: const Color(0xFF323232),
    onPressed: () { if (!busy) action(); },
    child: SizedBox(height: 37, child: Center(child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)))),
  )));

  Widget keyPanel() {
    final rows = numeric ? ['1234567890','@#&()-_+','!?:/'] : ['qwertyuiop','asdfghjkl','zxcvbnm'];
    return Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 620), child: Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: const Color(0xFF222222), borderRadius: BorderRadius.circular(22)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (int i = 0; i < rows.length; i++) Row(children: [
          if (i == 2 && !numeric) key('Shift', () => setState(() => shift = !shift)),
          for (int j = 0; j < rows[i].length; j++) key(shift && !numeric ? rows[i][j].toUpperCase() : rows[i][j], () => insert(shift && !numeric ? rows[i][j].toUpperCase() : rows[i][j]), first: i == 0 && j == 0),
          if (i == 2) key('⌫', erase),
        ]),
        Row(children: [
          key(numeric ? 'ABC' : '123', () => setState(() => numeric = !numeric)),
          key('@', () => insert('@')),
          key('SPACE', () => insert(' '), flex: 3),
          key('.', () => insert('.')),
          key('بستن', () { setState(() => keyboard = false); (field == 0 ? emailFocus : passwordFocus).requestFocus(); }, flex: 2),
          key(field == 0 ? 'بعدی' : 'ورود', () { if (field == 0) { setState(() => field = 1); } else { login(); } }, flex: 2),
        ]),
      ]),
    )));
  }

  Widget panel(List<Widget> children) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(border: Border.all(color: const Color(0xFF242424)), borderRadius: BorderRadius.circular(24)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF181818),
    body: SafeArea(child: LayoutBuilder(builder: (context, box) => SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 4, child: panel([
            Center(child: Image.asset('assets/images/filmcase_logo.png', width: 48, height: 48)),
            const SizedBox(height: 10),
            const Text('فیلم کیس', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('برای ورود، از حساب موجود خود استفاده کنید. برای ثبت‌نام به وب‌سایت یا نسخه موبایل مراجعه کنید.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: busy ? null : () => context.go('/home'), child: const Text('ادامه به عنوان مهمان')),
          ])),
          const SizedBox(width: 20),
          Expanded(flex: 6, child: panel([
            const Text('ورود به حساب کاربری', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            input(0, 'ایمیل', emailFocus),
            input(1, 'رمز عبور', passwordFocus),
            if (error != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(error!, style: const TextStyle(color: Colors.redAccent))),
            FilledButton(focusNode: loginFocus, style: FilledButton.styleFrom(backgroundColor: const Color(0xFF4855A3), minimumSize: const Size(double.infinity, 46)), onPressed: busy ? null : login, child: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('ورود به حساب')),
          ])),
        ]),
        if (keyboard && !busy) ...[const SizedBox(height: 12), keyPanel()],
      ]),
    ))),
  );
}
