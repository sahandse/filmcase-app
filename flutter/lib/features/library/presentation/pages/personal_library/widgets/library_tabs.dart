import 'package:flutter/material.dart';

/// دکمه‌های بالای کتابخانه شخصی: لیست علاقه‌مندی و تب‌های وضعیت تماشا.
class LibraryTabs extends StatelessWidget {
  const LibraryTabs({
    super.key,
    required this.savedCount,
    required this.activeCount,
    required this.finishedCount,
    required this.tab,
    required this.onOpenWatchlist,
    required this.onSelectActive,
    required this.onSelectFinished,
  });

  final int savedCount;
  final int activeCount;
  final int finishedCount;
  final int tab;
  final VoidCallback onOpenWatchlist;
  final VoidCallback onSelectActive;
  final VoidCallback onSelectFinished;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Wrap(spacing: 8, runSpacing: 8, children: [
        OutlinedButton.icon(
          onPressed: onOpenWatchlist,
          icon: const Icon(Icons.bookmark_border),
          label: Text('می‌خواهم ببینم ($savedCount)'),
        ),
        ChoiceChip(
          label: Text('در حال تماشا ($activeCount)'),
          selected: tab == 1,
          onSelected: (_) => onSelectActive(),
        ),
        ChoiceChip(
          label: Text('تماشا شده ($finishedCount)'),
          selected: tab != 1,
          onSelected: (_) => onSelectFinished(),
        ),
      ]),
    );
  }
}
