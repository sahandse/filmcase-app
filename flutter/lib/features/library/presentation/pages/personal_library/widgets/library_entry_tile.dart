import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/features/history/domain/entities/watch_history_entry.dart';
import 'package:filmcase/features/tv/tv_catalog.dart';
import 'package:flutter/material.dart';

/// یک ردیف در فهرست کتابخانه شخصی.
class LibraryEntryTile extends StatelessWidget {
  const LibraryEntryTile({super.key, required this.entry, required this.onOpen});

  final WatchHistoryEntry entry;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final done = entry.completed;
    final tile = ListTile(
      leading: Icon(
        done ? Icons.check_circle_outline : Icons.play_circle_outline,
        color: done ? AppColors.muted : AppColors.primary,
      ),
      title: Text(entry.title),
      subtitle: LinearProgressIndicator(value: entry.progress),
      onTap: TvDevice.active ? null : onOpen,
    );
    return TvDevice.active ? TvFocusTile(onPressed: onOpen, child: tile) : tile;
  }
}
