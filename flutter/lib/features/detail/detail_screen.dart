import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/di/service_locator.dart';
import '../../core/models/filmcase_models.dart';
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
      final resp = await _api.getRaw('/titles/$slug');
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
        t = MediaTitle.fromJson(data);
      }
      setState(() {
        _title = t;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  dynamic _decode(String s) {
    try {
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
    return Scaffold(
      appBar: AppBar(title: Text(t.displayTitle)),
      body: ListView(
        children: [
          if (t.backdropUrl != null || t.posterUrl != null)
            CachedNetworkImage(
              imageUrl: t.backdropUrl ?? t.posterUrl ?? '',
              height: 220,
              width: double.infinity,
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) => Container(height: 220, color: Colors.grey.shade800),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.displayTitle, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                if (t.rating != null) Text('امتیاز: ${t.rating}'),
                if (t.year != null) Text('سال: ${t.year}'),
                if (t.runtime != null) Text('مدت زمان: ${t.runtime} دقیقه'),
                if (t.genres.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final g in t.genres) Chip(label: Text(g.name)),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                if (t.overview != null && t.overview!.isNotEmpty) Text(t.overview!),
                const SizedBox(height: 16),
                if (t.streams.isNotEmpty || t.seasons.isEmpty)
                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => _startPlay(t),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('پخش'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () => _startDownload(t),
                        icon: const Icon(Icons.download),
                        label: const Text('دانلود'),
                      ),
                    ],
                  ),
                if (t.seasons.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text('فصل‌ها و قسمت‌ها', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  for (final season in t.seasons)
                    ExpansionTile(
                      title: Text(season.displayName),
                      initiallyExpanded: t.seasons.length == 1,
                      children: [
                        for (final ep in season.episodes)
                          ListTile(
                            title: Text(ep.displayLabel),
                            subtitle: ep.name != null && ep.name!.isNotEmpty ? Text(ep.name!) : null,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.play_arrow),
                                  onPressed: () => _startPlay(t, streams: ep.streams),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.download),
                                  onPressed: () => _startDownload(
                                    t,
                                    streams: ep.streams,
                                    episodeLabel: '${season.displayName} - ${ep.displayLabel}',
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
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
