import 'dart:convert';

import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/calendar_entry.dart';
import '../../domain/repository/release_calendar_repository.dart';
import '../../release_calendar.dart';
import '../datasources/release_calendar_remote_datasource.dart';

/// ساخت ردیف‌های تقویم انتشار از پاسخ خام API.
@LazySingleton(as: ReleaseCalendarRepository)
class ReleaseCalendarRepositoryImpl implements ReleaseCalendarRepository {
  ReleaseCalendarRepositoryImpl(this._remote);

  final ReleaseCalendarRemoteDataSource _remote;

  @override
  Future<List<CalendarEntry>> load(DateTime start, DateTime end) async {
    final raw = await _remote.fetch(
      from: calendarDateLabel(start),
      to: calendarDateLabel(end),
    );
    final decoded = jsonDecode(raw);
    final data =
        decoded is Map && decoded['data'] is List ? decoded['data'] as List : const [];
    final rows = <CalendarEntry>[];
    for (final rawEntry in data.whereType<Map>()) {
      final entry = Map<String, dynamic>.from(rawEntry);
      final date = DateTime.tryParse((entry['date'] ?? '').toString());
      final titleRaw = entry['title'];
      if (date == null || titleRaw is! Map) continue;
      final title = MediaTitle.fromJson(Map<String, dynamic>.from(titleRaw));
      if (!FamilyMode.allows(title) || title.slug == null || title.slug!.isEmpty) {
        continue;
      }
      final kind = (entry['kind'] ?? '').toString();
      if (kind == 'episode') {
        final season = entry['season'] is Map ? entry['season'] as Map : const {};
        final episode = entry['episode'] is Map ? entry['episode'] as Map : const {};
        final seasonNo = season['number']?.toString() ?? '';
        final epLabel = (episode['label'] ??
                (episode['number'] != null ? 'قسمت ${episode['number']}' : ''))
            .toString();
        final epName = (episode['name'] ?? '').toString();
        rows.add(CalendarEntry(
          date: calendarDay(date),
          title: title,
          subtitle: [
            'فصل $seasonNo',
            epLabel,
            if (epName.isNotEmpty) epName,
          ].where((s) => s.trim().isNotEmpty).join(' • '),
          poster: title.posterUrl,
          still: (episode['still_url'] ?? '').toString().isEmpty
              ? null
              : episode['still_url'].toString(),
          available: _streamsAvailable(episode['streams']),
          isEpisode: true,
        ));
      } else {
        rows.add(CalendarEntry(
          date: calendarDay(date),
          title: title,
          subtitle: title.type == 'series' ? 'سریال' : 'فیلم',
          poster: title.posterUrl,
          available: title.streams.any((s) =>
              (s['url']?.toString() ?? '').isNotEmpty &&
              s['playable'] != false &&
              s['access_mode'] != 'paid'),
        ));
      }
    }
    rows.sort((a, b) => a.date.compareTo(b.date));
    return rows;
  }

  bool _streamsAvailable(dynamic raw) {
    if (raw is! List) return false;
    return raw.any((s) =>
        s is Map &&
        (s['url']?.toString() ?? '').isNotEmpty &&
        s['playable'] != false &&
        s['access_mode'] != 'paid');
  }
}
