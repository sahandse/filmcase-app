import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'package:filmcase/core/models/download_models.dart';
import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/core/ui/filmcase_ui.dart';

class DownloadCard extends StatelessWidget {
  const DownloadCard({
    super.key,
    required this.entry,
    required this.formatBytes,
    required this.onPlayOffline,
    required this.onRetry,
    required this.onDelete,
    required this.onPause,
    required this.onResume,
  });

  final DownloadEntry entry;
  final String Function(int) formatBytes;
  final VoidCallback onPlayOffline;
  final VoidCallback onRetry;
  final VoidCallback onDelete;
  final VoidCallback onPause;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (entry.posterUrl != null && entry.posterUrl!.isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: CachedNetworkImage(
                      imageUrl: entry.posterUrl!,
                      memCacheWidth: 240,
                      maxWidthDiskCache: 360,
                      width: 64,
                      height: 92,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) =>
                          Container(width: 64, height: 92, color: AppColors.background),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.title,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      if (entry.subtitle != null && entry.subtitle!.isNotEmpty)
                        Text(entry.subtitle!,
                            style: const TextStyle(fontSize: 12, color: AppColors.muted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(
                        '${entry.qualityLabel}${entry.audioTag != null ? ' • ${entry.audioTag}' : ''}',
                        style: const TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'حذف دانلود',
                  icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.muted),
                  onPressed: onDelete,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (entry.status == DownloadStatus.completed)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('آماده پخش • ${formatBytes(entry.totalBytes > 0 ? entry.totalBytes : entry.downloadedBytes)}'),
                  if (entry.isVideo)
                    ElevatedButton.icon(
                      onPressed: onPlayOffline,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('پخش آفلاین'),
                    ),
                ],
              )
            else if (entry.status == DownloadStatus.failed)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('ناموفق', style: TextStyle(color: Colors.red)),
                  TextButton(onPressed: onRetry, child: const Text('تلاش مجدد')),
                ],
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(entry.status == DownloadStatus.paused
                          ? 'متوقف'
                          : entry.status == DownloadStatus.pending
                              ? 'در صف'
                              : 'در حال دانلود'),
                      TextButton(
                        onPressed: entry.status == DownloadStatus.paused ? onResume : onPause,
                        child: Text(entry.status == DownloadStatus.paused ? 'ادامه' : 'توقف'),
                      ),
                      Flexible(
                        child: Text(
                          '${entry.progressPercent}%${entry.totalBytes > 0 ? ' (${formatBytes(entry.downloadedBytes)} / ${formatBytes(entry.totalBytes)})' : ''}',
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: entry.totalBytes > 0
                        ? LinearProgressIndicator(value: entry.progressFraction, minHeight: 6)
                        : const LinearProgressIndicator(minHeight: 6),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
