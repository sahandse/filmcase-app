import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/di/service_locator.dart';
import '../../core/models/download_models.dart';
import '../../core/theme/app_theme.dart';
import 'download_repository.dart';

enum DownloadListFilter { all, active, completed, failed }

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  late final DownloadRepository _repo = sl<DownloadRepository>();
  DownloadListFilter _filter = DownloadListFilter.all;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _repo.loadPersistedAndSync();
  }

  List<DownloadEntry> _filtered(List<DownloadEntry> entries) {
    switch (_filter) {
      case DownloadListFilter.all:
        return entries;
      case DownloadListFilter.active:
        return entries.where((e) => e.status == DownloadStatus.pending || e.status == DownloadStatus.running || e.status == DownloadStatus.paused).toList();
      case DownloadListFilter.failed:
        return entries.where((e) => e.status == DownloadStatus.failed).toList();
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
            tooltip:'بروزرسانی دانلودها',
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
          final completed = entries.where((e) => e.status == DownloadStatus.completed).toList();
          final totalCompleted = completed.fold<int>(0, (s, e) => s + (e.totalBytes > 0 ? e.totalBytes : e.downloadedBytes));
          final filtered = _filtered(entries).where((e)=>e.title.toLowerCase().contains(_query.toLowerCase())).toList();

          return Column(
            children: [
              Padding(padding:const EdgeInsets.fromLTRB(16,12,16,8),child:Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:AppColors.surface,borderRadius:BorderRadius.circular(18),border:Border.all(color:AppColors.border)),child:Row(children:[
                const Icon(Icons.folder_copy_outlined,color:AppColors.primary,size:32),const SizedBox(width:12),
                Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('کتابخانه آفلاین',style:TextStyle(fontWeight:FontWeight.bold,fontSize:17)),Text(_formatBytes(totalCompleted)+' حجم فایل‌های کامل',style:const TextStyle(color:AppColors.muted,fontSize:12))])),
                Column(children:[Text(completed.length.toString()+' / '+entries.length.toString(),style:const TextStyle(color:AppColors.primary,fontSize:19,fontWeight:FontWeight.bold)),const Text('تکمیل‌شده',style:TextStyle(fontSize:11))]),
              ]))),
              if(entries.isNotEmpty) Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:6),child:TextField(onChanged:(value)=>setState(()=>_query=value),decoration:const InputDecoration(hintText:'جستجو در دانلودها',prefixIcon:Icon(Icons.search),isDense:true))),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(
                  children: [
                    _filterChip('همه', DownloadListFilter.all),
                    const SizedBox(width: 8),
                    _filterChip('فعال', DownloadListFilter.active),
                    const SizedBox(width: 8),
                    _filterChip('کامل', DownloadListFilter.completed),
                    const SizedBox(width: 8),
                    _filterChip('ناموفق', DownloadListFilter.failed),
                  ],
                )),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: filtered.isEmpty
                    ? Center(child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.download_for_offline_outlined,size:64,color:AppColors.muted),const SizedBox(height:14),Text(entries.isEmpty?'هنوز دانلودی ندارید':'فایلی در این فیلتر نیست'),if(entries.isEmpty)TextButton(onPressed:()=>context.go('/movies'),child:const Text('مشاهده فیلم‌ها'))]))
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
                              final entry = filtered[i];
                              final subtitle = _repo.offlineSubtitlePath(entry);
                              context.push(Uri(path: '/player', queryParameters: {'url': path, 'title': entry.title}).toString(), extra: <Map<String, dynamic>>[{'url': path, if (subtitle != null) 'subtitle_url': subtitle}]);
                            }
                          },
                          onRetry: () => _repo.retryDownload(filtered[i]),
                          onDelete: () async {
                            final entry = filtered[i];
                            final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(title: const Text('حذف دانلود؟'), content: Text(entry.title), actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('انصراف')), TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('حذف'))]));
                            if (confirmed == true) await _repo.deleteDownload(entry);
                          },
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
                if (entry.posterUrl != null && entry.posterUrl!.isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: CachedNetworkImage(imageUrl: entry.posterUrl!, memCacheWidth: 240, maxWidthDiskCache: 360,
                      width: 64,
                      height: 92,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(width: 64, height: 92, color: AppColors.background),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15), maxLines: 2, overflow: TextOverflow.ellipsis),
                      if (entry.subtitle != null && entry.subtitle!.isNotEmpty)
                        Text(entry.subtitle!, style: const TextStyle(fontSize: 12, color: AppColors.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(
                        '${entry.qualityLabel}${entry.audioTag != null ? ' • ${entry.audioTag}' : ''}',
                        style: const TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip:'حذف دانلود',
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
                      Text(entry.status == DownloadStatus.paused ? 'متوقف' : entry.status == DownloadStatus.pending ? 'در صف' : 'در حال دانلود'),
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