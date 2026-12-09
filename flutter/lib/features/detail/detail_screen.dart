import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';

import '../../core/api/api_client.dart';
import '../../core/family/family_mode.dart';
import '../../core/di/service_locator.dart';
import '../../core/models/filmcase_models.dart';
import '../../core/theme/app_theme.dart';
import '../downloads/download_repository.dart';
import '../tv/tv_catalog.dart';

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
  int _seasonIndex = 0;
  int _section = 0;
  bool _saved = false;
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
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _saved = (prefs.getStringList('filmcase_saved_titles') ?? []).contains(widget.slug);
        _seasonIndex = 0;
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
    if (!forDownload) {
      final prefs = await SharedPreferences.getInstance();
      final quality = prefs.getString('filmcase_default_quality') ?? 'ask';
      if (!mounted) return null;
      if (quality != 'ask') {
        final matching = valid.where((s) { final label = (s['quality_label'] ?? s['quality'] ?? '').toString().toLowerCase(); return label.contains(quality) || (quality == '2160' && label.contains('4k')); }).toList();
        if (matching.length == 1) return matching.first;
      }
    }

    if (TvDevice.active) {
      return showDialog<Map<String, dynamic>>(context: context, builder: (ctx) => AlertDialog(backgroundColor: const Color(0xFF181818), title: const Text('انتخاب کیفیت پخش'), content: SizedBox(width: 480, height: 300, child: ListView.builder(itemCount: valid.length, itemBuilder: (_, i) { final s = valid[i]; return TvFocusTile(autofocus: i == 0, onPressed: () => Navigator.pop(ctx, s), child: ListTile(leading: const Icon(Icons.play_arrow), title: Text((s['quality_label'] ?? s['quality'] ?? 'اصلی').toString()), subtitle: Text((s['audio_tag'] ?? '').toString()))); })), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف'))]));
    }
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

  Future<void> _startPlay(MediaTitle t, {List<Map<String, dynamic>>? streams, String? episodeKey, String? episodeLabel}) async {
    if (!FamilyMode.allows(t)) return;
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
    final alternatives = sourceStreams.where((s) => (s['url']?.toString() ?? '').isNotEmpty && s['playable'] != false).toList();
    for (final item in alternatives) { FamilyMode.approve(item['url'].toString(), t); }
    final slug = t.slug ?? widget.slug ?? '';
    final key = episodeKey == null ? slug : '$slug:$episodeKey';
    await context.push(Uri(path: '/player', queryParameters: {'url': url, 'title': episodeLabel == null ? t.displayTitle : '${t.displayTitle} - $episodeLabel', 'slug': slug, 'mediaKey': key, if (t.posterUrl != null) 'poster': t.posterUrl!}).toString(), extra: alternatives);
  }

  Future<void> _startDownload(
    MediaTitle t, {
    List<Map<String, dynamic>>? streams,
    String? episodeLabel,
  }) async {
    final sourceStreams = streams ?? t.streams;
    if (FamilyMode.enabled.value || TvDevice.active) return;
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
    final prefs = await SharedPreferences.getInstance();
    final entry = await _downloads.enqueueDownload(
      wifiOnly: prefs.getBool('filmcase_wifi_only') ?? false,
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

  Future<void> _toggleSaved() async {
    final key = widget.slug;
    if (key == null || key.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final items = prefs.getStringList('filmcase_saved_titles') ?? [];
    final saved = !items.contains(key);
    if (saved) {
      items.add(key);
    } else {
      items.remove(key);
    }
    await prefs.setStringList('filmcase_saved_titles', items);
    if (!mounted) return;
    setState(() => _saved = saved);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(saved ? 'به لیست تماشا اضافه شد' : 'از لیست تماشا حذف شد')));
  }

  bool _hasVariant(Map<String, dynamic> stream, String variant) {
    final tag = [stream['variant'], stream['audio_tag']].join(' ').toLowerCase();
    return variant == 'dub'
        ? tag.contains('dub') || tag.contains('دوبله')
        : tag.contains('sub') || tag.contains('زیرنویس');
  }

  List<String> _names(dynamic raw) {
    if (raw is String) return raw.split(RegExp(r'[,،]')).map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    if (raw is List) return raw.map((v) => v is Map ? (v['name'] ?? v['title'] ?? '').toString() : v.toString()).where((s) => s.trim().isNotEmpty).toList();
    return [];
  }


  Widget _tvDetail(MediaTitle t) {
    final playable = t.streams.where(_tvPlayable).toList();
    final hasEpisodes = t.seasons.any((s) => s.episodes.any((e) => e.streams.any(_tvPlayable)));
    final omdb = _metadata['omdb'] is Map ? _metadata['omdb'] as Map : {};
    final cast = _names(_metadata['cast'] ?? _metadata['actors'] ?? omdb['Actors']);
    final countries = _names(_metadata['countries'] ?? _metadata['country'] ?? omdb['Country']);
    final update = (_metadata['update_label'] ?? _metadata['last_episode_label'] ?? '').toString();
    return TvShell(location: '/home', child: Scaffold(
      backgroundColor: const Color(0xFF181818),
      body: Stack(fit: StackFit.expand, children: [
        CachedNetworkImage(imageUrl: t.backdropUrl ?? t.posterUrl ?? '', fit: BoxFit.cover, alignment: Alignment.centerLeft, errorWidget: (_, __, ___) => const SizedBox.shrink()),
        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft, colors: [Color(0xEF101114), Color(0x99101114), Color(0x22101114)]))),
        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x22000000), Colors.transparent, Color(0xFF181818)], stops: [0, .35, .95]))),
        LayoutBuilder(builder: (context, constraints) {
          final compact = constraints.maxHeight < 540;
          final font = compact ? 14.0 : 17.0;
          return SingleChildScrollView(padding: EdgeInsets.fromLTRB(32, compact ? 20 : 42, 30, 24), child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: (constraints.maxHeight - (compact ? 44 : 66)).clamp(0.0, double.infinity).toDouble()),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Align(alignment: Alignment.centerRight, child: FractionallySizedBox(widthFactor: .62, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t.originalTitle?.isNotEmpty == true ? t.originalTitle! : t.displayTitle, style: TextStyle(fontSize: compact ? 27 : 36, fontWeight: FontWeight.w800), maxLines: 2, overflow: TextOverflow.ellipsis),
                if (t.originalTitle != null && t.originalTitle != t.displayTitle) Text(t.displayTitle, style: TextStyle(fontSize: font, color: Colors.white70)),
                const SizedBox(height: 14),
                Wrap(spacing: 12, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  if (t.rating != null) ...[
                    Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3), decoration: BoxDecoration(color: const Color(0xFFF5C518), borderRadius: BorderRadius.circular(4)), child: const Text('IMDb', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900))),
                    Text(t.rating.toString() + '/10', style: TextStyle(fontSize: font + 2, fontWeight: FontWeight.bold)),
                  ],
                  if (t.year != null) _tvPill(t.year.toString()),
                  if (t.ageRating?.isNotEmpty == true) _tvPill(t.ageRating!),
                ]),
                const SizedBox(height: 14),
                if (t.genres.isNotEmpty) Wrap(spacing: 14, runSpacing: 6, children: [const Text('ژانر:'), for (final g in t.genres.take(5)) Text(g.name)]),
                const SizedBox(height: 12),
                if (t.overview?.isNotEmpty == true) Text(t.overview!, maxLines: compact ? 3 : 5, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: font, height: 1.7)),
              ]))),
              const SizedBox(height: 18),
              if (cast.isNotEmpty) _tvInfo(Icons.person_outline, 'بازیگران', cast.take(5).toList()),
              if (countries.isNotEmpty) _tvInfo(Icons.flag_outlined, 'کشور', countries.take(3).toList()),
              if (update.isNotEmpty) _tvInfo(Icons.update, 'بروزرسانی', [update]),
              const SizedBox(height: 18),
              Wrap(spacing: 12, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                if (playable.isNotEmpty || hasEpisodes) TvFocusTile(autofocus: true, onPressed: () { if (hasEpisodes) { _tvEpisodes(t); } else { _startPlay(t); } }, child: Container(width: 230, height: 50, decoration: BoxDecoration(color: const Color(0xFF4855A3), borderRadius: BorderRadius.circular(10)), child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.play_arrow, size: 28), SizedBox(width: 10), Text('تماشای آنلاین', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))]))),
                if (playable.isEmpty && !hasEpisodes) const Text('لینک پخش در دسترس نیست'),
                TvFocusTile(onPressed: _toggleSaved, selected: _saved, child: SizedBox(width: 52, height: 50, child: Icon(_saved ? Icons.bookmark : Icons.bookmark_border))),
                if (t.runtime != null) _tvPill(t.runtime.toString() + ' دقیقه'),
                if (playable.any((s) => _hasVariant(s, 'sub')) || t.seasons.any((s) => s.episodes.any((e) => e.streams.any((v) => _hasVariant(v, 'sub'))))) _tvPill('CC • زیرنویس'),
                if (playable.any((s) => _hasVariant(s, 'dub'))) _tvPill('دوبله فارسی'),
                TvFocusTile(onPressed: () => context.pop(), child: const SizedBox(width: 52, height: 50, child: Icon(Icons.arrow_back))),
              ]),
            ]),
          ));
        }),
      ]),
    ));
  }

  bool _tvPlayable(Map<String, dynamic> s) => (s['url']?.toString() ?? '').isNotEmpty && s['playable'] != false && s['access_mode'] != 'paid';

  Widget _tvPill(String value) => Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: const Color(0xDD303030), borderRadius: BorderRadius.circular(20)), child: Text(value));

  Widget _tvInfo(IconData icon, String label, List<String> values) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
    Icon(icon, color: const Color(0xFFE9B949), size: 22),
    const SizedBox(width: 10),
    SizedBox(width: 78, child: Text(label)),
    Expanded(child: Wrap(spacing: 8, runSpacing: 6, children: values.map(_tvPill).toList())),
  ]));

  Future<void> _tvEpisodes(MediaTitle t) async {
    int selected = 0;
    final result = await showDialog<List<int>>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, update) => AlertDialog(
      backgroundColor: const Color(0xFF181818),
      title: Text(t.displayTitle),
      content: SizedBox(width: 700, height: 340, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(height: 46, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: t.seasons.length, separatorBuilder: (_, __) => const SizedBox(width: 8), itemBuilder: (_, i) => TvFocusTile(autofocus: i == 0, selected: selected == i, onPressed: () => update(() => selected = i), child: Padding(padding: const EdgeInsets.all(9), child: Text(t.seasons[i].displayName))))),
        const SizedBox(height: 14),
        Expanded(child: ListView.builder(itemCount: t.seasons[selected].episodes.length, itemBuilder: (_, i) {
          final e = t.seasons[selected].episodes[i];
          final available = e.streams.any(_tvPlayable);
          return Padding(padding: const EdgeInsets.only(bottom: 6), child: TvFocusTile(onPressed: () { if (available) Navigator.pop(ctx, [selected, i]); }, child: ListTile(
            leading: e.stillUrl == null ? const Icon(Icons.tv) : CachedNetworkImage(imageUrl: e.stillUrl!, width: 84, height: 48, fit: BoxFit.cover, errorWidget: (_, __, ___) => const Icon(Icons.tv)),
            title: Text(e.displayLabel),
            subtitle: e.name == null ? null : Text(e.name!),
            trailing: Icon(available ? Icons.play_circle_outline : Icons.lock_outline),
          )));
        })),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('بستن'))],
    )));
    if (!mounted || result == null) return;
    final season = t.seasons[result[0]];
    final ep = season.episodes[result[1]];
    await _startPlay(t, streams: ep.streams.where(_tvPlayable).toList(), episodeKey: '${season.id}:${season.number}:${ep.id}:${ep.number}', episodeLabel: '${season.displayName} - ${ep.displayLabel}');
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
    if (!FamilyMode.allows(t)) return Scaffold(appBar: AppBar(), body: const Center(child: Text('این عنوان در حالت کودک در دسترس نیست')));
    if (TvDevice.active) return _tvDetail(t);
    final meta = <String>[
      if (t.year != null) '${t.year}',
      if (t.runtime != null) '${t.runtime} دقیقه',
      if (t.rating != null) '★ ${t.rating}',
    ].join('  •  ');

    final playable = t.streams.where((s) => (s['url']?.toString() ?? '').isNotEmpty && s['playable'] != false).toList();
    final downloadable = t.streams.where((s) => (s['url']?.toString() ?? '').isNotEmpty && s['downloadable'] != false && !isHlsStreamUrl(s['url'].toString())).toList();
    final qualities = t.streams.map((s) => (s['quality_label'] ?? s['quality'] ?? '').toString()).where((s) => s.isNotEmpty).toSet().join(' / ');
    final dubbed = playable.where((s) => _hasVariant(s, 'dub')).toList();
    final subtitled = playable.where((s) => _hasVariant(s, 'sub')).toList();
    final cast = _names(_metadata['cast'] ?? _metadata['actors']);
    final countries = _names(_metadata['countries'] ?? _metadata['country']);
    final season = t.seasons.isEmpty ? null : t.seasons[_seasonIndex.clamp(0, t.seasons.length - 1).toInt()];
    final specs = <String, String>{
      if (countries.isNotEmpty) 'کشور': countries.join('، '),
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
        actions: [
          IconButton(tooltip: 'لیست تماشا', icon: Icon(_saved ? Icons.bookmark : Icons.bookmark_border), onPressed: _toggleSaved),
          IconButton(tooltip: 'کپی نام فیلم', icon: const Icon(Icons.copy), onPressed: () async {
            await Clipboard.setData(ClipboardData(text: t.displayTitle));
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نام عنوان کپی شد')));
          }),
        ],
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
                if (dubbed.isNotEmpty || subtitled.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    if (dubbed.isNotEmpty) OutlinedButton.icon(onPressed: () => _startPlay(t, streams: dubbed), icon: const Icon(Icons.mic), label: const Text('پخش دوبله')),
                    if (subtitled.isNotEmpty) OutlinedButton.icon(onPressed: () => _startPlay(t, streams: subtitled), icon: const Icon(Icons.closed_caption), label: const Text('پخش زیرنویس')),
                  ]),
                ],
                if (specs.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Wrap(spacing: 8, runSpacing: 8, children: [for (final entry in specs.entries)
                    Container(width: (MediaQuery.sizeOf(context).width - 48) / 2, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(entry.key, style: const TextStyle(fontSize: 11, color: AppColors.muted)), const SizedBox(height: 4), Text(entry.value, style: const TextStyle(fontWeight: FontWeight.w600))])),
                  ]),
                ],
                const SizedBox(height: 22),
                Wrap(spacing: 8, children: [
                  ChoiceChip(label: const Text('معرفی'), selected: _section == 0, onSelected: (_) => setState(() => _section = 0)),
                  ChoiceChip(label: Text(t.seasons.isEmpty ? 'لینک‌ها' : 'قسمت‌ها و لینک‌ها'), selected: _section == 1, onSelected: (_) => setState(() => _section = 1)),
                ]),
                if (_section == 0 && t.overview != null && t.overview!.isNotEmpty) ...[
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
                if (_section == 0 && (t.overview?.length ?? 0) > 160) TextButton(onPressed: () => setState(() => _expandedOverview = !_expandedOverview), child: Text(_expandedOverview ? 'نمایش کمتر' : 'ادامه خلاصه داستان')),
                if (_section == 0 && _metadata['director'] is String && (_metadata['director'] as String).trim().isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text('کارگردان: ${_metadata['director']}'),
                ],
                if (_section == 0 && cast.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const Text('بازیگران', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 6, children: [for (final name in cast) Chip(label: Text(name))]),
                ],
                if (_section == 1) ...[
                  const SizedBox(height: 16),
                  for (final stream in t.streams)
                    Card(child: ListTile(
                      title: Text((stream['quality_label'] ?? stream['quality'] ?? 'اصلی').toString()),
                      subtitle: Text([stream['audio_tag'], stream['size']].where((v) => v != null).join(' • ')),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(tooltip: 'پخش', icon: const Icon(Icons.play_arrow), onPressed: playable.contains(stream) ? () => _startPlay(t, streams: [stream]) : null),
                        IconButton(tooltip: 'دانلود', icon: const Icon(Icons.download_outlined), onPressed: downloadable.contains(stream) ? () => _startDownload(t, streams: [stream]) : null),
                      ]),
                    )),
                  if (season != null) ...[
                    const SizedBox(height: 16),
                    const Text('انتخاب فصل', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 6, children: [
                      for (int j = 0; j < t.seasons.length; j++)
                        ChoiceChip(label: Text(t.seasons[j].displayName), selected: _seasonIndex == j, onSelected: (_) => setState(() => _seasonIndex = j)),
                    ]),
                    const SizedBox(height: 12),
                    Text('${season.episodes.length} قسمت'),
                    if (season.episodes.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('قسمتی برای این فصل موجود نیست')),
                    for (final ep in season.episodes)
                      Padding(padding: const EdgeInsets.only(top: 8), child: Card(child: ListTile(
                        leading: ep.stillUrl == null ? const Icon(Icons.tv) : ClipRRect(borderRadius: BorderRadius.circular(6), child: CachedNetworkImage(imageUrl: ep.stillUrl!, width: 76, height: 48, fit: BoxFit.cover, errorWidget: (_, __, ___) => const Icon(Icons.tv))),
                        title: Text(ep.displayLabel),
                        subtitle: ep.name == null ? null : Text(ep.name!, maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(tooltip: 'پخش قسمت', icon: const Icon(Icons.play_arrow), onPressed: ep.streams.any((s) => (s['url']?.toString() ?? '').isNotEmpty && s['playable'] != false) ? () => _startPlay(t, streams: ep.streams, episodeKey: '${season.id}:${season.number}:${ep.id}:${ep.number}', episodeLabel: '${season.displayName} - ${ep.displayLabel}') : null),
                          IconButton(tooltip: 'دانلود قسمت', icon: const Icon(Icons.download_outlined), onPressed: ep.streams.any((s) => (s['url']?.toString() ?? '').isNotEmpty && s['downloadable'] != false && !isHlsStreamUrl(s['url'].toString())) ? () => _startDownload(t, streams: ep.streams, episodeLabel: '${season.displayName} - ${ep.displayLabel}') : null),
                        ]),
                      ))),
                  ],
                  if (season == null && t.streams.isEmpty) const Text('لینکی موجود نیست'),
                ],

              ],
            ),
          ),
        ],
      ),
    );
  }
}
