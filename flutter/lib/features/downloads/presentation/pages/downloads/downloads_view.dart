import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:filmcase/core/models/download_models.dart';
import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/core/ui/filmcase_ui.dart';
import 'package:filmcase/features/downloads/presentation/pages/downloads/controller/cubit/downloads_cubit.dart';
import 'package:filmcase/features/downloads/presentation/pages/downloads/controller/cubit/downloads_state.dart';
import 'package:filmcase/features/downloads/presentation/pages/downloads/controller/cubit/downloads_state.dart';
import 'package:filmcase/features/downloads/presentation/pages/downloads/widgets/download_card.dart';

class DownloadsView extends StatelessWidget {
  const DownloadsView({super.key});

  String _formatBytes(int bytes) {
    final kb = bytes / 1024.0;
    final mb = kb / 1024.0;
    final gb = mb / 1024.0;
    if (gb >= 1.0) return '${gb.toStringAsFixed(2)} GB';
    if (mb >= 1.0) return '${mb.toStringAsFixed(1)} MB';
    if (kb >= 1.0) return '${kb.toStringAsFixed(0)} KB';
    return '$bytes B';
  }

  List<DownloadEntry> _filtered(DownloadsState state) {
    List<DownloadEntry> entries;
    switch (state.filter) {
      case DownloadListFilter.all:
        entries = state.entries;
        break;
      case DownloadListFilter.active:
        entries = state.entries
            .where((e) =>
                e.status == DownloadStatus.pending ||
                e.status == DownloadStatus.running ||
                e.status == DownloadStatus.paused)
            .toList();
        break;
      case DownloadListFilter.failed:
        entries = state.entries.where((e) => e.status == DownloadStatus.failed).toList();
        break;
      case DownloadListFilter.completed:
        entries = state.entries.where((e) => e.status == DownloadStatus.completed).toList();
        break;
    }
    final q = state.query.toLowerCase();
    if (q.isEmpty) return entries;
    return entries.where((e) => e.title.toLowerCase().contains(q)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DownloadsCubit, DownloadsState>(
      builder: (context, state) {
        final cubit = context.read<DownloadsCubit>();
        final entries = state.entries;
        final completed = entries.where((e) => e.status == DownloadStatus.completed).toList();
        final totalCompleted = completed.fold<int>(
            0, (s, e) => s + (e.totalBytes > 0 ? e.totalBytes : e.downloadedBytes));
        final filtered = _filtered(state);

        return Scaffold(
          appBar: AppBar(
            title: const Text('دانلودها'),
            actions: [
              IconButton(
                tooltip: 'بروزرسانی دانلودها',
                icon: const Icon(Icons.refresh),
                onPressed: () => cubit.sync(),
              ),
            ],
          ),
          body: state.loading
              ? const FilmcaseLoading()
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.folder_copy_outlined, color: AppColors.primary, size: 32),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('کتابخانه آفلاین',
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                                  Text('${_formatBytes(totalCompleted)} حجم فایل‌های کامل',
                                      style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                                ],
                              ),
                            ),
                            Column(
                              children: [
                                Text('${completed.length} / ${entries.length}',
                                    style: const TextStyle(color: AppColors.primary, fontSize: 19, fontWeight: FontWeight.bold)),
                                const Text('تکمیل‌شده', style: TextStyle(fontSize: 11)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (entries.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        child: TextField(
                          onChanged: (value) => cubit.setQuery(value),
                          decoration: const InputDecoration(
                            hintText: 'جستجو در دانلودها',
                            prefixIcon: Icon(Icons.search),
                            isDense: true,
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _filterChip(context, cubit, 'همه', DownloadListFilter.all),
                            const SizedBox(width: 8),
                            _filterChip(context, cubit, 'فعال', DownloadListFilter.active),
                            const SizedBox(width: 8),
                            _filterChip(context, cubit, 'کامل', DownloadListFilter.completed),
                            const SizedBox(width: 8),
                            _filterChip(context, cubit, 'ناموفق', DownloadListFilter.failed),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: filtered.isEmpty
                          ? FilmcaseEmpty(
                              icon: Icons.download_for_offline_outlined,
                              title: entries.isEmpty ? 'هنوز دانلودی ندارید' : 'فایلی در این فیلتر نیست',
                              actionLabel: entries.isEmpty ? 'مشاهده فیلم‌ها' : null,
                              onAction: entries.isEmpty ? () => context.go('/movies') : null,
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 12),
                              itemBuilder: (context, i) => DownloadCard(
                                entry: filtered[i],
                                formatBytes: _formatBytes,
                                onPlayOffline: () {
                                  final path = cubit.repository.buildOfflinePlaybackPath(filtered[i]);
                                  if (path != null) {
                                    final entry = filtered[i];
                                    final subtitle = cubit.repository.offlineSubtitlePath(entry);
                                    context.push(
                                      Uri(path: '/player', queryParameters: {'url': path, 'title': entry.title})
                                          .toString(),
                                      extra: <Map<String, dynamic>>[
                                        {'url': path, if (subtitle != null) 'subtitle_url': subtitle}
                                      ],
                                    );
                                  }
                                },
                                onRetry: () => cubit.retry(filtered[i]),
                                onDelete: () async {
                                  final entry = filtered[i];
                                  final confirmed = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: const Text('حذف دانلود؟'),
                                      content: Text(entry.title),
                                      actions: [
                                        TextButton(
                                            onPressed: () => Navigator.pop(context, false),
                                            child: const Text('انصراف')),
                                        TextButton(
                                            onPressed: () => Navigator.pop(context, true),
                                            child: const Text('حذف')),
                                      ],
                                    ),
                                  );
                                  if (confirmed == true) await cubit.delete(entry);
                                },
                                onPause: () => cubit.pause(filtered[i]),
                                onResume: () => cubit.resume(filtered[i]),
                              ),
                            ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _filterChip(BuildContext context, DownloadsCubit cubit, String label, DownloadListFilter f) {
    return ChoiceChip(
      label: Text(label),
      selected: cubit.state.filter == f,
      onSelected: (_) => cubit.setFilter(f),
    );
  }
}
