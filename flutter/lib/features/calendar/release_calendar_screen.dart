import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/api/api_client.dart';
import '../../core/di/injection_container.dart';
import '../../core/family/family_mode.dart';
import '../../core/models/filmcase_models.dart';
import '../../core/ui/filmcase_ui.dart';
import '../tv/tv_catalog.dart';
import 'release_calendar.dart';

class _CalendarRow {
  const _CalendarRow({required this.date, required this.title, required this.subtitle, required this.poster, required this.available, this.isEpisode = false, this.still});
  final DateTime date;
  final MediaTitle title;
  final String subtitle;
  final String? poster;
  final String? still;
  final bool available;
  final bool isEpisode;
}

bool _streamsAvailable(dynamic raw) {
  if (raw is! List) return false;
  return raw.any((s) => s is Map && (s['url']?.toString() ?? '').isNotEmpty && s['playable'] != false && s['access_mode'] != 'paid');
}

class ReleaseCalendarScreen extends StatefulWidget {
  const ReleaseCalendarScreen({super.key});
  @override
  State<ReleaseCalendarScreen> createState() => _ReleaseCalendarScreenState();
}

class _ReleaseCalendarScreenState extends State<ReleaseCalendarScreen> {
  final _api = sl<ApiClient>();
  List<_CalendarRow> _rows = [];
  bool _loading = true, _failed = false;
  int _generation = 0, _offset = 0;
  bool _todayOnly = false;
  static const _days = ['دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه', 'شنبه', 'یکشنبه'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    ++_generation;
    super.dispose();
  }

  DateTime get _weekStart {
    final now = calendarDay(DateTime.now());
    return DateTime(now.year, now.month, now.day - ((now.weekday + 1) % 7) + 7 * _offset);
  }

  Future<void> _load() async {
    if (FamilyMode.enabled.value) return;
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _failed = false;
    });
    final now = calendarDay(DateTime.now());
    final start = _todayOnly ? now : _weekStart;
    final end = _todayOnly ? now : DateTime(start.year, start.month, start.day + 6);
    try {
      final response = await _api.getRaw('/calendar', queryParams: {
        'from': calendarDateLabel(start),
        'to': calendarDateLabel(end),
      });
      if (!response.isSuccessful) throw StateError('calendar');
      final decoded = jsonDecode(response.rawBody);
      final data = decoded is Map && decoded['data'] is List ? decoded['data'] as List : const [];
      final rows = <_CalendarRow>[];
      for (final raw in data.whereType<Map>()) {
        final entry = Map<String, dynamic>.from(raw);
        final date = DateTime.tryParse((entry['date'] ?? '').toString());
        final titleRaw = entry['title'];
        if (date == null || titleRaw is! Map) continue;
        final title = MediaTitle.fromJson(Map<String, dynamic>.from(titleRaw));
        if (!FamilyMode.allows(title) || title.slug == null || title.slug!.isEmpty) continue;
        final kind = (entry['kind'] ?? '').toString();
        if (kind == 'episode') {
          final season = entry['season'] is Map ? entry['season'] as Map : const {};
          final episode = entry['episode'] is Map ? entry['episode'] as Map : const {};
          final seasonNo = season['number']?.toString() ?? '';
          final epLabel = (episode['label'] ?? (episode['number'] != null ? 'قسمت ${episode['number']}' : '')).toString();
          final epName = (episode['name'] ?? '').toString();
          rows.add(_CalendarRow(
            date: calendarDay(date),
            title: title,
            subtitle: ['فصل $seasonNo', epLabel, if (epName.isNotEmpty) epName].where((s) => s.trim().isNotEmpty).join(' • '),
            poster: title.posterUrl,
            still: (episode['still_url'] ?? '').toString().isEmpty ? null : episode['still_url'].toString(),
            available: _streamsAvailable(episode['streams']),
            isEpisode: true,
          ));
        } else {
          rows.add(_CalendarRow(
            date: calendarDay(date),
            title: title,
            subtitle: title.type == 'series' ? 'سریال' : 'فیلم',
            poster: title.posterUrl,
            available: title.streams.any((s) => (s['url']?.toString() ?? '').isNotEmpty && s['playable'] != false && s['access_mode'] != 'paid'),
          ));
        }
      }
      rows.sort((a, b) => a.date.compareTo(b.date));
      if (!mounted || generation != _generation || FamilyMode.enabled.value) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          _failed = true;
          _loading = false;
        });
      }
    }
  }

  Widget _action(String label, IconData icon, VoidCallback action, {bool selected = false}) {
    final child = Padding(
      padding: const EdgeInsets.all(10),
      child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 18), const SizedBox(width: 5), Text(label)]),
    );
    return TvDevice.active ? TvFocusTile(onPressed: action, selected: selected, child: child) : OutlinedButton(onPressed: action, child: child);
  }

  @override
  Widget build(BuildContext context) {
    if (FamilyMode.enabled.value) return const Scaffold(body: Center(child: Text('در حالت کودک در دسترس نیست')));
    final now = calendarDay(DateTime.now());
    final start = _todayOnly ? now : _weekStart;
    final end = _todayOnly ? now : DateTime(start.year, start.month, start.day + 6);
    return Scaffold(
      appBar: AppBar(title: const Text('تقویم انتشار'), actions: [
        IconButton(tooltip: 'بروزرسانی', onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
      ]),
      body: _loading
          ? const FilmcaseLoading()
          : _failed
              ? FilmcaseRetry(onRetry: _load, title: 'دریافت تقویم ناموفق بود')
              : Column(children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                      _action('هفته قبل', Icons.chevron_right, () => setState(() {
                            _todayOnly = false;
                            _offset--;
                            _load();
                          })),
                      _action('این هفته', Icons.date_range, () => setState(() {
                            _todayOnly = false;
                            _offset = 0;
                            _load();
                          }), selected: !_todayOnly && _offset == 0),
                      _action('امروز', Icons.today, () => setState(() {
                            _todayOnly = true;
                            _load();
                          }), selected: _todayOnly),
                      _action('هفته بعد', Icons.chevron_left, () => setState(() {
                            _todayOnly = false;
                            _offset++;
                            _load();
                          })),
                    ]),
                  ),
                  Text(calendarDateLabel(start) + ' — ' + calendarDateLabel(end), textAlign: TextAlign.center),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text('تاریخ‌های انتشار فیلم‌ها و قسمت‌های سریال از IMDb (OMDb) و آرشیو سایت.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
                  ),
                  Expanded(
                    child: _rows.isEmpty
                        ? const FilmcaseEmpty(icon: Icons.calendar_month, title: 'تاریخ انتشاری ثبت نشده', detail: 'برای این بازه تاریخ انتشار در آرشیو وجود ندارد.')
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: _rows.length,
                            itemBuilder: (context, index) {
                              final row = _rows[index];
                              final label = row.date.isAfter(now) ? 'تاریخ اعلام‌شده' : row.available ? 'لینک پخش موجود' : 'تاریخ انتشار';
                              void open() {
                                if (FamilyMode.allows(row.title)) context.push('/detail/' + Uri.encodeComponent(row.title.slug!));
                              }

                              final tile = ListTile(
                                leading: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: SizedBox(
                                    width: 48,
                                    height: 64,
                                    child: CachedNetworkImage(
                                      imageUrl: row.still ?? row.poster ?? '',
                                      memCacheWidth: 240,
                                      fit: BoxFit.cover,
                                      errorWidget: (_, __, ___) => const Icon(Icons.movie_outlined),
                                    ),
                                  ),
                                ),
                                title: Text(row.title.displayTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
                                subtitle: Text([if (row.subtitle.isNotEmpty) row.subtitle, label].join(' • '), maxLines: 2, overflow: TextOverflow.ellipsis),
                                trailing: const Icon(Icons.chevron_left),
                                onTap: TvDevice.active ? null : open,
                              );
                              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                if (index == 0 || _rows[index - 1].date != row.date)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    child: Text(_days[row.date.weekday - 1] + ' • ' + calendarDateLabel(row.date), style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)),
                                  ),
                                Card(child: TvDevice.active ? TvFocusTile(onPressed: open, child: tile) : tile),
                              ]);
                            },
                          ),
                  ),
                ]),
    );
  }
}
