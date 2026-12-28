import 'package:flutter/material.dart';

/// دکمه‌های فیلتر نوع عنوان در آرشیو ژانر.
class GenreArchiveTypeFilter extends StatelessWidget {
  const GenreArchiveTypeFilter({
    super.key,
    required this.type,
    required this.onTypeSelected,
  });

  final String type;
  final ValueChanged<String> onTypeSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: [
        for (final option in const {'': 'همه', 'movie': 'فیلم', 'series': 'سریال'}.entries)
          ChoiceChip(
            label: Text(option.value),
            selected: type == option.key,
            onSelected: (_) => onTypeSelected(option.key),
          ),
      ],
    );
  }
}
