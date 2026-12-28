import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/features/history/domain/entities/watch_history_entry.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'history_entry_tile.dart';

/// فهرست تاریخچه تماشا یا پیام خالی بودن آن.
class HistoryList extends StatelessWidget {
  const HistoryList({
    super.key,
    required this.entries,
    required this.onRemove,
  });

  final List<WatchHistoryEntry> entries;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.history, size: 64, color: AppColors.muted),
          SizedBox(height: 12),
          Text('تاریخچه‌ای موجود نیست'),
        ]),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: entries.length,
      itemBuilder: (context, i) {
        final entry = entries[i];
        return HistoryEntryTile(
          entry: entry,
          onOpen: () {
            if (entry.slug.isNotEmpty) {
              context.push('/detail/${Uri.encodeComponent(entry.slug)}');
            }
          },
          onRemove: () => onRemove(entry.key),
        );
      },
    );
  }
}
