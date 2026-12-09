import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/di/service_locator.dart';
import '../../core/models/filmcase_models.dart';
import '../../core/theme/app_theme.dart';
import '../downloads/download_repository.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key, this.slug});
  final String? slug;
  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late final ApiClient _api = sl<ApiClient>();
  late final DownloadRepository _downloads = sl<DownloadRepository>();
  MediaTitle? _title;
  Map<String, dynamic> _metadata = {};
  bool _expandedOverview = false;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final slug = widget.slug ?? '';
      final resp = await _api.getRaw('/titles/${Uri.encodeComponent(slug)}');
      if (!mounted) return;
      if (!resp.isSuccessful) {
        setState(() {
          _error = resp.errorMessage;
          _loading = false;
        });
        return;
      }
      final decoded = resp.rawBody.isEmpty ? null : _decode(resp.rawBody);
      MediaTitle? t;
      if (decoded is Map) {
        final map = Map<String, dynamic>.from(decoded);
        final data = map['data'] is Map ? Map<String, dynamic>.from(map['data']) : map;
        final item = data['title'] is Map ? Map<String, dynamic>.from(data['title'] as Map) : data;
        _metadata = item;
        t = MediaTitle.fromJson(item);
      }
      setState(() {
        _title = t;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  dynamic _decode(String s) {
    try {
      s = s.trim();
      if (s.startsWith('{') || s.startsWith('[')) {
        return jsonDecode(s);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> _pickStream(
    List<Map<String, dynamic>> streams, {
    required bool forDownload,
  }) async {
    final valid = streams.where((s) {
      final url = s['url']?.toString() ?? '';
      if (url.isEmpty) return false;
      if (forDownload) return s['downloadable'] != false && !isHlsStreamUrl(url);
      return s['playable'] != false;
    }).toList();

    if (valid.isEmpty) return null;
    if (valid.length == 1) return valid.first;

    return showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                forDownload ? 'انتخاب کیفیت دانلود' : 'انتخاب کیفیت پخش',
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
            ),
            for (final s in valid)
              ListTile(
                leading: Icon(forDownload ? Icons.download : Icons.play_arrow),
                title: Text((s['quality_label'] ?? s['quality'] ?? 'اصلی').toString()),
                subtitle: s['audio_tag'] != null ? Text(s['audio_tag'].toString()) : null,
                trailing: s['size'] != null ? Text(s['size'].toString()) : null,
                onTap: () => Navigator.of(ctx).pop(s),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _startPlay(MediaTitle t, {List<Map<String, dynamic>>? streams}) async {
    final sourceStreams = streams ?? t.streams;
    final hasAnyPlayable = sourceStreams.any(
      (s) => (s['url']?.toString() ?? '').isNotEmpty && s['playable'] != false,
    );
    if (!hasAnyPlayable) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لینک پخشی موجود نیست')),
      );
      return;
    }
    final stream = await _pickStream(sourceStreams, forDownload: false);
    if (stream == null || !mounted) return;
    final url = stream['url'].toString();
    context.push('/player?url=${Uri.encodeComponent(url)}');
  }

  Future<void> _startDownload(
    MediaTitle t, {
    List<Map<String, dynamic>>? streams,
    String? episodeLabel,
  }) async {
    final sourceStreams = streams ?? t.streams;
    final hasAnyDownloadable = sourceStreams.any((s) {
      final url = s['url']?.toString() ?? '';
      return url.isNotEmpty && s['downloadable'] != false && !isHlsStreamUrl(url);
    });
    if (!hasAnyDownloadable) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لینک دانلودی موجود نیست')),
      );
      return;
    }
    final stream = await _pickStream(sourceStreams, forDownload: true);
    if (stream == null) return;

    final url = stream['url'].toString();
    final qualityLabel = (stream['quality_label'] ?? stream['quality'] ?? 'اصلی').toString();
    final audioTag = stream['audio_tag']?.toString();
    final subtitleUrl = stream['subtitle_url']?.toString() ?? stream['subtitleUrl']?.toString();
    final entry = await _downloads.enqueueDownload(
      title: episodeLabel != null ? '${t.displayTitle} - $episodeLabel' : t.displayTitle,
      subtitle: t.year?.toString(),
      posterUrl: t.posterUrl,
      qualityLabel: qualityLabel,
      audioTag: audioTag,
      sourceUrl: url,
      subtitleUrl: subtitleUrl,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(entry != null ? 'دانلود شروع شد' : 'دانلود ناموفق')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: _load, child: const Text('تلاش مجدد')),
        ])),
      );
    }
    final t = _title;
    if (t == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('یافت نشد')));
    }
    final meta = <String>[
      if (t.year != null) '${t.year}',
      if (t.runtime != null) '${t.runtime} دقیقه',
      if (t.rating != null) '★ ${t.rating}',
    ].join('  •  ');

    final playable = t.streams.where((s) => (s['url']?.toString() ?? '').isNotEmpty && s['playable'] != false).toList();
    final downloadable = t.streams.where((s) => (s['url']?.toString() ?? '').isNotEmpty && s['downloadable'] != false && !isHlsStreamUrl(s['url'].toString())).toList();
    final qualities = t.streams.map((s) => (s['quality_label'] ?? s['quality'] ?? '').toString()).where((s) => s.isNotEmpty).toSet().join(' / ');
    final specs = <String, String>{
      if (t.runtime != null) 'مدت زمان': '${t.runtime} دقیقه',
      if (t.year != null) 'سال انتشار': '${t.year}',
      if (qualities.isNotEmpty) 'کیفیت': qualities,
      if (t.status != null && t.status!.isNotEmpty) 'وضعیت': t.status!,
    };
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const SizedBox.shrink(),
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          if (t.backdropUrl != null || t.posterUrl != null)
            Stack(
              children: [
                CachedNetworkImage(
                  imageUrl: t.backdropUrl ?? t.posterUrl ?? '',
                  height: (MediaQuery.sizeOf(context).height * .46).clamp(280.0, 480.0).toDouble(),
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) => Container(height: (MediaQuery.sizeOf(context).height * .46).clamp(280.0, 480.0).toDouble(), color: AppColors.surface),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.45),
                          Colors.transparent,
                          AppColors.background,
                        ],
                        stops: const [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                ),
              ],
            )
          else
            const SizedBox(height: 88),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.displayTitle,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.3),
                ),
                if (t.originalTitle != null && t.originalTitle != t.displayTitle) ...[
                  const SizedBox(height: 4),
                  Text(t.originalTitle!, style: const TextStyle(fontSize: 14, color: AppColors.muted)),
                ],
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(meta, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                ],
                if (t.genres.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final g in t.genres)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border, width: 0.8),
                          ),
                          child: Text(g.name, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                        ),
                    ],
                  ),
                ],
                if (t.streams.isNotEmpty || t.seasons.isEmpty) ...[
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: playable.isEmpty ? null : () => _startPlay(t),
                          icon: const Icon(Icons.play_arrow, size: 20),
                          label: const Text('پخش'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: downloadable.isEmpty ? null : () => _startDownload(t),
                          icon: const Icon(Icons.download_outlined, size: 20),
                          label: const Text('دانلود'),
                        ),
                      ),
                    ],
                  ),
                ],
                if (specs.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Wrap(spacing: 8, runSpacing: 8, children: [for (final entry in specs.entries)
                    Container(width: (MediaQuery.sizeOf(context).width - 48) / 2, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(entry.key, style: const TextStyle(fontSize: 11, color: AppColors.muted)), const SizedBox(height: 4), Text(entry.value, style: const TextStyle(fontWeight: FontWeight.w600))])),
                  ]),
                ],
                if (t.overview != null && t.overview!.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(
                    t.overview!,
                    maxLines: _expandedOverview ? null : 4,
                    overflow: _expandedOverview ? null : TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.7,
                      color: AppColors.onSurface.withValues(alpha: 0.84),
                    ),
                  ),
                ],
                if ((t.overview?.length ?? 0) > 160) TextButton(onPressed: () => setState(() => _expandedOverview = !_expandedOverview), child: Text(_expandedOverview ? 'نمایش کمتر' : 'ادامه خلاصه داستان')),
                if (_metadata['director'] is String && (_metadata['director'] as String).trim().isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text('کارگردان: ${_metadata['director']}'),
                ],
                if (t.seasons.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const Text('فصل‌ها و قسمت‌ها', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  for (final season in t.seasons)
                    Theme(
                      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        title: Text(season.displayName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                        initiallyExpanded: t.seasons.length == 1,
                        children: [
                          for (final ep in season.episodes) ...[
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(ep.displayLabel, style: const TextStyle(fontSize: 13.5)),
                              subtitle: ep.name != null && ep.name!.isNotEmpty
                                  ? Text(ep.name!, style: const TextStyle(fontSize: 12, color: AppColors.muted))
                                  : null,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.play_arrow_outlined, size: 22),
                                    onPressed: () => _startPlay(t, streams: ep.streams),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.download_outlined, size: 20),
                                    onPressed: () => _startDownload(
                                      t,
                                      streams: ep.streams,
                                      episodeLabel: '${season.displayName} - ${ep.displayLabel}',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(),
                          ],
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
