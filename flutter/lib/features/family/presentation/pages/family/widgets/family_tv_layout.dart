import 'package:filmcase/features/tv/tv_catalog.dart';
import 'package:filmcase/features/family/presentation/pages/family/controller/cubit/family_cubit.dart';
import 'package:filmcase/features/family/presentation/pages/family/controller/cubit/family_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'family_tv_field_tile.dart';
import 'family_tv_keypad.dart';
import 'family_tv_submit_button.dart';

/// چیدمان تلویزیون صفحه کنترل والدین.
class FamilyTvLayout extends StatefulWidget {
  const FamilyTvLayout({super.key, required this.state});

  final FamilyState state;

  @override
  State<FamilyTvLayout> createState() => _FamilyTvLayoutState();
}

class _FamilyTvLayoutState extends State<FamilyTvLayout> {
  final _pinFocus = FocusNode(debugLabel: 'Family pin');
  final _confirmFocus = FocusNode(debugLabel: 'Family confirm');

  @override
  void dispose() {
    _pinFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  Future<void> _submit(FamilyCubit cubit) async {
    final ok = await cubit.submit();
    if (ok && mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<FamilyCubit>();
    final state = widget.state;
    final active = state.active;
    return TvShell(
      location: '/family',
      child: Scaffold(
        backgroundColor: const Color(0xFF181818),
        body: SafeArea(
          child: LayoutBuilder(builder: (context, box) {
            final compact = box.maxHeight < 500;
            return SingleChildScrollView(
              padding: EdgeInsets.all(compact ? 12 : 22),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(children: [
                    Icon(Icons.family_restroom, size: compact ? 36 : 46, color: const Color(0xFF26C6DA)),
                    const SizedBox(height: 8),
                    Text(
                      active ? 'حالت کودک فعال است' : 'فعال‌سازی حالت کودک توسط والدین',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: compact ? 16 : 18,
                        color: const Color(0xFFF4F4F6),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'فقط عناوین دارای رده‌بندی مجاز نمایش داده می‌شوند. عناوین بدون رده‌بندی در حالت کودک پنهان هستند. این محدودیت مربوط به همین دستگاه است.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFFB8B8C2), fontSize: 12.5, height: 1.7),
                    ),
                    const SizedBox(height: 12),
                    FamilyTvFieldTile(
                      label: 'رمز والدین',
                      value: state.pin,
                      selected: state.field == 0,
                      compact: compact,
                      focusNode: _pinFocus,
                      onPressed: () => cubit.selectField(0),
                    ),
                    if (!active) ...[
                      const SizedBox(height: 8),
                      FamilyTvFieldTile(
                        label: 'تکرار رمز',
                        value: state.confirm,
                        selected: state.field == 1,
                        compact: compact,
                        focusNode: _confirmFocus,
                        onPressed: () => cubit.selectField(1),
                      ),
                    ],
                    if (state.error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(state.error!, style: const TextStyle(color: Colors.redAccent), textAlign: TextAlign.center),
                      ),
                    const SizedBox(height: 12),
                    FamilyTvKeypad(
                      compact: compact,
                      active: active,
                      field: state.field,
                      onDigit: cubit.typeDigit,
                      onErase: cubit.erase,
                      onSubmit: () => _submit(cubit),
                      onToggleField: cubit.toggleField,
                    ),
                    const SizedBox(height: 12),
                    FamilyTvSubmitButton(
                      active: active,
                      onPressed: state.busy ? () {} : () => _submit(cubit),
                    ),
                  ]),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
