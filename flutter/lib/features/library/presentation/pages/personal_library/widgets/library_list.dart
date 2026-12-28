import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/features/history/domain/entities/watch_history_entry.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'library_entry_tile.dart';

/// فهرست ردیف‌های کتابخانه شخصی یا پیام خالی بودن آن.
class LibraryList extends StatelessWidget {
  const LibraryList({super.key, required this.rows});

  final List<WatchHistoryEntry> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return const Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.play_circle_outline, size: 52, color: AppColors.muted),
          SizedBox(height: 10),
          Text('هنوز موردی ثبت نشده', style: TextStyle(color: AppColors.muted)),
        ]),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: rows.length,
      separatorBuilder: (_, __) => const Divider(height: 1, indent: 16, endIndent: 16),
      itemBuilder: (context, index) {
        final entry = rows[index];
        void open() {
          if (entry.slug.isNotEmpty && !FamilyMode.enabled.value) {
            context.push('/detail/${Uri.encodeComponent(entry.slug)}');
          }
        }

        return LibraryEntryTile(entry: entry, onOpen: open);
      },
    );
  }
}
