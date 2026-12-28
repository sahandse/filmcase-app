import 'package:flutter/material.dart';

/// دکمه‌های فیلتر «همه» و «نیمه‌تمام» در تاریخچه تماشا.
class HistoryFilterChips extends StatelessWidget {
  const HistoryFilterChips({
    super.key,
    required this.unfinished,
    required this.onFilterSelected,
  });

  final bool unfinished;
  final ValueChanged<bool> onFilterSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Wrap(spacing: 8, children: [
        ChoiceChip(
          label: const Text('همه'),
          selected: !unfinished,
          onSelected: (_) => onFilterSelected(false),
        ),
        ChoiceChip(
          label: const Text('نیمه‌تمام'),
          selected: unfinished,
          onSelected: (_) => onFilterSelected(true),
        ),
      ]),
    );
  }
}
