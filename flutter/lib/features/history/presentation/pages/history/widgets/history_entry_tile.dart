import 'package:cached_network_image/cached_network_image.dart';
import 'package:filmcase/features/history/domain/entities/watch_history_entry.dart';
import 'package:flutter/material.dart';

/// کارت یک ردیف تاریخچه تماشا.
class HistoryEntryTile extends StatelessWidget {
  const HistoryEntryTile({
    super.key,
    required this.entry,
    required this.onOpen,
    required this.onRemove,
  });

  final WatchHistoryEntry entry;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsets.all(12),
          leading: entry.poster.isEmpty
              ? const Icon(Icons.history)
              : CachedNetworkImage(
                  imageUrl: entry.poster,
                  memCacheWidth: 240,
                  maxWidthDiskCache: 360,
                  width: 54,
                  height: 80,
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) => const Icon(Icons.movie),
                ),
          title: Text(
            entry.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(entry.completed ? 'تماشا شده' : '${(entry.progress * 100).round()}٪'),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: entry.progress,
              minHeight: 5,
              borderRadius: BorderRadius.circular(8),
            ),
          ]),
          onTap: onOpen,
          trailing: IconButton(
            tooltip: 'حذف از تاریخچه',
            icon: const Icon(Icons.close),
            onPressed: onRemove,
          ),
        ),
      ),
    );
  }
}
