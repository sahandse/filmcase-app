import 'dart:io';

enum DownloadStatus { pending, running, paused, completed, failed }

class DownloadEntry {
  DownloadEntry({
    required this.id,
    this.downloadManagerId = -1,
    required this.title,
    this.subtitle,
    this.posterUrl,
    required this.qualityLabel,
    this.audioTag,
    required this.sourceUrl,
    required this.localFilePath,
    this.status = DownloadStatus.pending,
    this.downloadedBytes = 0,
    this.totalBytes = 0,
    this.createdAtMs,
    this.subtitleUrl,
    this.wifiOnly = false,
  });

  final String id;
  final int downloadManagerId;
  final String title;
  final String? subtitle;
  final String? posterUrl;
  final String qualityLabel;
  final String? audioTag;
  final String sourceUrl;
  final String localFilePath;
  final DownloadStatus status;
  final int downloadedBytes;
  final int totalBytes;
  final int? createdAtMs;
  final String? subtitleUrl;
  final bool wifiOnly;

  DownloadEntry copyWith({
    int? downloadManagerId,
    String? title,
    String? subtitle,
    String? posterUrl,
    String? qualityLabel,
    String? audioTag,
    String? sourceUrl,
    String? localFilePath,
    DownloadStatus? status,
    int? downloadedBytes,
    int? totalBytes,
    int? createdAtMs,
    String? subtitleUrl,
    bool? wifiOnly,
  }) {
    return DownloadEntry(
      id: id,
      downloadManagerId: downloadManagerId ?? this.downloadManagerId,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      posterUrl: posterUrl ?? this.posterUrl,
      qualityLabel: qualityLabel ?? this.qualityLabel,
      audioTag: audioTag ?? this.audioTag,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      localFilePath: localFilePath ?? this.localFilePath,
      status: status ?? this.status,
      downloadedBytes: downloadedBytes ?? this.downloadedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      subtitleUrl: subtitleUrl ?? this.subtitleUrl,
      wifiOnly: wifiOnly ?? this.wifiOnly,
    );
  }

  double get progressFraction {
    if (totalBytes > 0) {
      return (downloadedBytes / totalBytes).clamp(0.0, 1.0);
    }
    if (status == DownloadStatus.completed) return 1.0;
    return 0.0;
  }

  int get progressPercent => (progressFraction * 100).toInt().clamp(0, 100);

  bool get isVideo =>
      !localFilePath.toLowerCase().endsWith('.srt') &&
      !localFilePath.toLowerCase().endsWith('.vtt');

  File get file => File(localFilePath);

  Map<String, dynamic> toJson() => {
        'id': id,
        'dm_id': downloadManagerId,
        'title': title,
        'subtitle': subtitle ?? '',
        'poster_url': posterUrl ?? '',
        'quality_label': qualityLabel,
        'audio_tag': audioTag ?? '',
        'source_url': sourceUrl,
        'local_file_path': localFilePath,
        'status': status.name.toUpperCase(),
        'downloaded_bytes': downloadedBytes,
        'total_bytes': totalBytes,
        'created_at_ms': createdAtMs ?? DateTime.now().millisecondsSinceEpoch,
        'subtitle_url': subtitleUrl ?? '',
        'wifi_only': wifiOnly,
      };

  factory DownloadEntry.fromJson(Map<String, dynamic> json) {
    DownloadStatus parseStatus(String? s) {
      switch ((s ?? '').toUpperCase()) {
        case 'RUNNING':
          return DownloadStatus.running;
        case 'PAUSED':
          return DownloadStatus.paused;
        case 'COMPLETED':
          return DownloadStatus.completed;
        case 'FAILED':
          return DownloadStatus.failed;
        default:
          return DownloadStatus.pending;
      }
    }

    String? nullable(String? v) => (v == null || v.trim().isEmpty) ? null : v;
    return DownloadEntry(
      id: (json['id'] ?? '').toString(),
      downloadManagerId: (json['dm_id'] as num?)?.toInt() ?? -1,
      title: (json['title'] ?? '').toString(),
      subtitle: nullable(json['subtitle']?.toString()),
      posterUrl: nullable(json['poster_url']?.toString()),
      qualityLabel: (json['quality_label'] ?? 'اصلی').toString(),
      audioTag: nullable(json['audio_tag']?.toString()),
      sourceUrl: (json['source_url'] ?? '').toString(),
      localFilePath: (json['local_file_path'] ?? '').toString(),
      status: parseStatus(json['status']?.toString()),
      downloadedBytes: (json['downloaded_bytes'] as num?)?.toInt() ?? 0,
      totalBytes: (json['total_bytes'] as num?)?.toInt() ?? 0,
      createdAtMs: (json['created_at_ms'] as num?)?.toInt(),
      subtitleUrl: nullable(json['subtitle_url']?.toString()),
      wifiOnly: json['wifi_only'] == true,
    );
  }
}