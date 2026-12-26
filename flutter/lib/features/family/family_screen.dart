import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/family/family_mode.dart';
import '../tv/tv_catalog.dart';

class FamilyScreen extends StatefulWidget {
  const FamilyScreen({super.key});
  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen> {
  final _pin = TextEditingController();
  final _confirm = TextEditingController();
  final _pinFocus = FocusNode(debugLabel: 'Family pin');
  final _confirmFocus = FocusNode(debugLabel: 'Family confirm');
  int _field = 0;
  bool _busy = false;
  String? _error;
  @override
  void dispose() { _pin.dispose(); _confirm.dispose(); _pinFocus.dispose(); _confirmFocus.dispose(); super.dispose(); }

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

  void _type(String digit) {
    if (_busy) return;
    final active = FamilyMode.enabled.value;
    if (!active && _field == 0 && _pin.text.length >= 6) _field = 1;
    final target = (_field == 0 || active) ? _pin : _confirm;
    if (target.text.length >= 6) return;
    setState(() { target.text += digit; _error = null; });
  }

  void _erase() {
    if (_busy) return;
    final active = FamilyMode.enabled.value;
    final target = (_field == 0 || active) ? _pin : _confirm;
    if (target.text.isEmpty) {
      if (!active && _field == 1) setState(() => _field = 0);
      return;
    }
    setState(() { target.text = target.text.substring(0, target.text.length - 1); _error = null; });
  }

  Widget _tvBuild(bool active) => TvShell(location: '/family', child: Scaffold(
    backgroundColor: const Color(0xFF181818),
    body: SafeArea(child: LayoutBuilder(builder: (context, box) {
      final compact = box.maxHeight < 500;
      Widget fieldTile(String label, String value, int index, FocusNode node) => TvFocusTile(
        focusNode: node,
        selected: _field == index,
        onPressed: () => setState(() => _field = index),
        fill: const Color(0xFF222222),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: compact ? 7 : 11),
          child: Row(children: [
            Expanded(child: Text(label, style: const TextStyle(color: Color(0xFFF4F4F6), fontWeight: FontWeight.w700))),
            Text(value.isEmpty ? '— — — — — —' : List.filled(value.length, '●').join(' '), textDirection: TextDirection.ltr, style: const TextStyle(letterSpacing: 2, fontSize: 17, color: Color(0xFFFF8A00))),
          ]),
        ),
      );
      Widget digit(String label, VoidCallback action, {bool autofocus = false}) => Expanded(
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: TvFocusTile(
            autofocus: autofocus,
            fill: const Color(0xFF323232),
            onPressed: action,
            child: SizedBox(height: compact ? 38 : 48, child: Center(child: Text(label, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)))),
          ),
        ),
      );
      return SingleChildScrollView(
        padding: EdgeInsets.all(compact ? 12 : 22),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(children: [
              Icon(Icons.family_restroom, size: compact ? 36 : 46, color: const Color(0xFF26C6DA)),
              const SizedBox(height: 8),
              Text(active ? 'حالت کودک فعال است' : 'فعال‌سازی حالت کودک توسط والدین', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: compact ? 16 : 18, color: const Color(0xFFF4F4F6))),
              const SizedBox(height: 8),
              const Text('فقط عناوین دارای رده‌بندی مجاز نمایش داده می‌شوند. عناوین بدون رده‌بندی در حالت کودک پنهان هستند. این محدودیت مربوط به همین دستگاه است.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFB8B8C2), fontSize: 12.5, height: 1.7)),
              const SizedBox(height: 12),
              fieldTile('رمز والدین', _pin.text, 0, _pinFocus),
              if (!active) ...[const SizedBox(height: 8), fieldTile('تکرار رمز', _confirm.text, 1, _confirmFocus)],
              if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: Colors.redAccent), textAlign: TextAlign.center)),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 330),
                child: Column(children: [
                  for (final row in const [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9']])
                    Row(children: [for (int i = 0; i < row.length; i++) digit(row[i], () => _type(row[i]), autofocus: row.first == '1' && i == 0)]),
                  Row(children: [
                    digit('⌫', _erase),
                    digit('0', () => _type('0')),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: TvFocusTile(
                          onPressed: active ? _submit : () => setState(() => _field = _field == 0 ? 1 : 0),
                          fill: const Color(0xFF323232),
                          child: SizedBox(height: compact ? 38 : 48, child: Center(child: Text(active ? 'تأیید' : _field == 0 ? 'تکرار رمز' : 'بازگشت', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)))),
                        ),
                      ),
                    ),
                  ]),
                ]),
              ),
              const SizedBox(height: 12),
              TvFocusTile(
                onPressed: _busy ? () {} : _submit,
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  decoration: BoxDecoration(color: const Color(0xFFFF8A00), borderRadius: BorderRadius.circular(10)),
                  child: Center(child: Text(active ? 'تأیید والدین' : 'فعال‌سازی', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w800, fontSize: 16))),
                ),
              ),
            ]),
          ),
        ),
      );
    })),
  ));

  @override
  Widget build(BuildContext context) {
    final active = FamilyMode.enabled.value;
    if (TvDevice.active) return _tvBuild(active);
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
