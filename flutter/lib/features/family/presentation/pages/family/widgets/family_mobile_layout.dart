import 'package:filmcase/features/family/presentation/pages/family/controller/cubit/family_cubit.dart';
import 'package:filmcase/features/family/presentation/pages/family/controller/cubit/family_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// چیدمان موبایل صفحه کنترل والدین.
class FamilyMobileLayout extends StatefulWidget {
  const FamilyMobileLayout({super.key, required this.state});

  final FamilyState state;

  @override
  State<FamilyMobileLayout> createState() => _FamilyMobileLayoutState();
}

class _FamilyMobileLayoutState extends State<FamilyMobileLayout> {
  final _pin = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = await context.read<FamilyCubit>().submit();
    if (ok && mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<FamilyCubit>();
    final state = widget.state;
    final active = state.active;
    return Scaffold(
      appBar: AppBar(title: const Text('کنترل والدین')),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        const Icon(Icons.family_restroom, size: 64, color: Color(0xFF26C6DA)),
        const SizedBox(height: 16),
        Text(
          active ? 'حالت کودک فعال است' : 'فعال‌سازی حالت کودک توسط والدین',
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        const SizedBox(height: 12),
        const Text(
          'فقط عناوین دارای رده‌بندی مجاز نمایش داده می‌شوند. عناوین بدون رده‌بندی در حالت کودک پنهان هستند. این محدودیت مربوط به همین دستگاه است.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _pin,
          enabled: !state.busy,
          obscureText: true,
          maxLength: 6,
          keyboardType: TextInputType.number,
          onChanged: cubit.setPin,
          decoration: const InputDecoration(labelText: 'رمز والدین'),
        ),
        if (!active)
          TextField(
            controller: _confirm,
            enabled: !state.busy,
            obscureText: true,
            maxLength: 6,
            keyboardType: TextInputType.number,
            onChanged: cubit.setConfirm,
            decoration: const InputDecoration(labelText: 'تکرار رمز'),
          ),
        if (state.error != null) Text(state.error!, style: const TextStyle(color: Colors.redAccent)),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: state.busy ? null : _submit,
          child: Text(active ? 'تأیید والدین' : 'فعال‌سازی'),
        ),
      ]),
    );
  }
}
