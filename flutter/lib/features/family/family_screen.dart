import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/family/family_mode.dart';

class FamilyScreen extends StatefulWidget {
  const FamilyScreen({super.key});
  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen> {
  final _pin = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;
  @override
  void dispose() { _pin.dispose(); _confirm.dispose(); super.dispose(); }

  Future<void> _submit() async {
    if (_busy) return;
    final active = FamilyMode.enabled.value;
    if (!RegExp(r'^\d{6}$').hasMatch(_pin.text) || (!active && _pin.text != _confirm.text)) {
      setState(() => _error = 'رمز شش‌رقمی معتبر و تکرار آن را وارد کنید.');
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      final ok = active ? await FamilyMode.deactivate(_pin.text) : await FamilyMode.activate(_pin.text);
      if (!mounted) return;
      if (ok) { context.go('/home'); return; }
      setState(() => _error = 'رمز یا درخواست معتبر نیست. در صورت تلاش‌های مکرر، بعداً دوباره امتحان کنید.');
    } catch (_) {
      if (mounted) setState(() => _error = 'ذخیره تنظیمات امن انجام نشد.');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    final active = FamilyMode.enabled.value;
    return Scaffold(appBar: AppBar(title: const Text('کنترل والدین')), body: ListView(padding: const EdgeInsets.all(24), children: [
      const Icon(Icons.family_restroom, size: 64, color: Color(0xFF26C6DA)),
      const SizedBox(height: 16),
      Text(active ? 'حالت کودک فعال است' : 'فعال‌سازی حالت کودک توسط والدین', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
      const SizedBox(height: 12),
      const Text('فقط عناوین دارای رده‌بندی مجاز نمایش داده می‌شوند. عناوین بدون رده‌بندی در حالت کودک پنهان هستند. این محدودیت مربوط به همین دستگاه است.', textAlign: TextAlign.center),
      const SizedBox(height: 24),
      TextField(controller: _pin, enabled: !_busy, obscureText: true, maxLength: 6, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'رمز والدین')),
      if (!active) TextField(controller: _confirm, enabled: !_busy, obscureText: true, maxLength: 6, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'تکرار رمز')),
      if (_error != null) Text(_error!, style: const TextStyle(color: Colors.redAccent)),
      const SizedBox(height: 16),
      ElevatedButton(onPressed: _busy ? null : _submit, child: Text(active ? 'تأیید والدین' : 'فعال‌سازی')),
    ]));
  }
}
