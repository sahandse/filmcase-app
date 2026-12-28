import 'package:flutter/material.dart';

/// دکمه‌های فیلتر نوع عنوان در مرکز بروزرسانی.
class ContentUpdatesFilterBar extends StatelessWidget {
  const ContentUpdatesFilterBar({
    super.key,
    required this.selectedType,
    required this.onTypeSelected,
  });

  final String selectedType;
  final ValueChanged<String> onTypeSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Wrap(
        spacing: 8,
        children: [
          for (final option in const {'': 'همه', 'movie': 'فیلم', 'series': 'سریال'}.entries)
            ChoiceChip(
              label: Text(option.value),
              selected: selectedType == option.key,
              onSelected: (_) => onTypeSelected(option.key),
            ),
        ],
      ),
    );
  }
}
