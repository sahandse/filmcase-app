import 'package:filmcase/features/tv/tv_catalog.dart';
import 'package:flutter/material.dart';

/// صفحه‌کلید عددی صفحه تلویزیون برای ورود رمز.
class FamilyTvKeypad extends StatelessWidget {
  const FamilyTvKeypad({
    super.key,
    required this.compact,
    required this.active,
    required this.field,
    required this.onDigit,
    required this.onErase,
    required this.onSubmit,
    required this.onToggleField,
  });

  final bool compact;
  final bool active;
  final int field;
  final ValueChanged<String> onDigit;
  final VoidCallback onErase;
  final VoidCallback onSubmit;
  final VoidCallback onToggleField;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 330),
      child: Column(children: [
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(children: [
            for (var i = 0; i < row.length; i++)
              _digit(row[i], () => onDigit(row[i]), autofocus: row.first == '1' && i == 0),
          ]),
        Row(children: [
          _digit('⌫', onErase),
          _digit('0', () => onDigit('0')),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: TvFocusTile(
                onPressed: active ? onSubmit : onToggleField,
                fill: const Color(0xFF323232),
                child: SizedBox(
                  height: compact ? 38 : 48,
                  child: Center(
                    child: Text(
                      active ? 'تأیید' : field == 0 ? 'تکرار رمز' : 'بازگشت',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ]),
    );
  }

  Widget _digit(String label, VoidCallback action, {bool autofocus = false}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: TvFocusTile(
          autofocus: autofocus,
          fill: const Color(0xFF323232),
          onPressed: action,
          child: SizedBox(
            height: compact ? 38 : 48,
            child: Center(
              child: Text(label, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            ),
          ),
        ),
      ),
    );
  }
}
