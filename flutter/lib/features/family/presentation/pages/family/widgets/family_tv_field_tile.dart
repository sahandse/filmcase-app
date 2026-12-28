import 'package:filmcase/features/tv/tv_catalog.dart';
import 'package:flutter/material.dart';

/// خانه ورود رمز در صفحه تلویزیون.
class FamilyTvFieldTile extends StatelessWidget {
  const FamilyTvFieldTile({
    super.key,
    required this.label,
    required this.value,
    required this.selected,
    required this.compact,
    required this.focusNode,
    required this.onPressed,
  });

  final String label;
  final String value;
  final bool selected;
  final bool compact;
  final FocusNode focusNode;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TvFocusTile(
      focusNode: focusNode,
      selected: selected,
      onPressed: onPressed,
      fill: const Color(0xFF222222),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: compact ? 7 : 11),
        child: Row(children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: Color(0xFFF4F4F6), fontWeight: FontWeight.w700)),
          ),
          Text(
            value.isEmpty ? '— — — — — —' : List.filled(value.length, '●').join(' '),
            textDirection: TextDirection.ltr,
            style: const TextStyle(letterSpacing: 2, fontSize: 17, color: Color(0xFFFF8A00)),
          ),
        ]),
      ),
    );
  }
}
