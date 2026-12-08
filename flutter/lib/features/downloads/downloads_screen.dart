import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/di/service_locator.dart';
import '../../core/models/download_models.dart';
import 'download_repository.dart';

enum DownloadListFilter { all, active, completed }

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  late final DownloadRepository _repo = sl<DownloadRepository>();
  DownloadListFilter _filter = DownloadListFilter.all;
  StreamSubscription? _sub;

  @override
  void initState() {
    super.initState();
    _repo.loadPersistedAndSync();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  List<DownloadEntry> _filtered(List<DownloadEntry> entries) {
    switch (_filter) {
      case DownloadListFilter.all:
        return entries;
      case DownloadListFilter.active:
        return entries.where((e) => e.status != DownloadStatus.completed).toList();
      case DownloadListFilter.completed:
        return entries.where((e) => e.status == DownloadStatus.completed).toList();
    }
  }

  String _formatBytes(int bytes) {
    final kb = bytes / 1024.0;
    final mb = kb / 1024.0;
    final gb = mb / 1024.0;
    if (gb >= 1.0) return '${gb.toStringAsFixed(2)} GB';
    if (mb >= 1.0) return '${mb.toStringAsFixed(1)} MB';
    if (kb >= 1.0) return '${kb.toStringAsFixed(0)} KB';
    return '$bytes B';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('دانلودها'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _repo.syncStatuses(),
          ),
        ],
      ),
      body: StreamBuilder<List<DownloadEntry>>(
        stream: _repo.downloads,
        initialData: _repo.current,
        builder: (context, snapshot) {
          final entries = snapshot.data ?? const <DownloadEntry>[];
          final activeCount = entries.where((e) =>
              e.status == DownloadStatus.pending ||
              e.status == DownloadStatus.running ||
              e.status == DownloadStatus.paused).length;
          final completed = entries.where((e) => e.status == DownloadStatus.completed).toList();
          final totalCompleted = completed.fold<int>(0, (s, e) => s + (e.totalBytes > 0 ? e.totalBytes : e.downloadedBytes));
          final filtered = _filtered(entries);

          return Column(
            children: [
              if (entries.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text('${entries.length} فایل${totalCompleted > 0 ? ' • ${_formatBytes(totalCompleted)}' : ''}'),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    _filterChip('همه', DownloadListFilter.all),
                    const SizedBox(width: 8),
                    _filterChip('فعال', DownloadListFilter.active),
                    const SizedBox(width: 8),
                    _filterChip('کامل', DownloadListFilter.completed),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(child: Text('دانلودی وجود ندارد'))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, i) => _DownloadCard(
                          entry: filtered[i],
                          formatBytes: _formatBytes,
                          onPlayOffline: () {
                            final path = _repo.buildOfflinePlaybackPath(filtered[i]);
                            if (path != null) {
                              context.push('/player?url=${Uri.encodeComponent(path)}');
                            }
                          },
                          onRetry: () => _repo.retryDownload(filtered[i]),
                          onDelete: () => _repo.deleteDownload(filtered[i]),
                          onPause: () => _repo.pauseDownload(filtered[i]),
                          onResume: () => _repo.resumeDownload(filtered[i]),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _filterChip(String label, DownloadListFilter f) {
    final selected = _filter == f;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _filter = f),
    );
  }
}

class _DownloadCard extends StatelessWidget {
  const _DownloadCard({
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
                if (entry.posterUrl != null && entry.posterUrl!.isNotEmpty)
                  CachedNetworkImage(
                    imageUrl: entry.posterUrl!,
                    width: 50,
                    height: 75,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => const SizedBox(width: 50, height: 75),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.title, style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                      if (entry.subtitle != null && entry.subtitle!.isNotEmpty)
                        Text(entry.subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text('${entry.qualityLabel}${entry.audioTag != null ? ' • ${entry.audioTag}' : ''}'),
                    ],
                  ),
                ),
                IconButton(icon: const Icon(Icons.delete_outline), onPressed: onDelete),
              ],
            ),
            const SizedBox(height: 8),
            if (entry.status == DownloadStatus.completed)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('کامل • ${formatBytes(entry.totalBytes > 0 ? entry.totalBytes : entry.downloadedBytes)}'),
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
                      Text(entry.status == DownloadStatus.paused ? 'متوقف' : 'در حال دانلود'),
                      if (entry.status != DownloadStatus.pending)
                        TextButton(
                          onPressed: entry.status == DownloadStatus.paused ? onResume : onPause,
                          child: Text(entry.status == DownloadStatus.paused ? 'ادامه' : 'توقف'),
                        ),
                      Text('${entry.progressPercent}%${entry.totalBytes > 0 ? ' (${formatBytes(entry.downloadedBytes)} / ${formatBytes(entry.totalBytes)})' : ''}'),
                    ],
                  ),
                  if (entry.totalBytes > 0)
                    LinearProgressIndicator(value: entry.progressFraction)
                  else
                    const LinearProgressIndicator(),
                ],
              ),
          ],
        ),
      ),
    );
  }
}