import 'package:equatable/equatable.dart';
import 'package:filmcase/features/calendar/domain/entities/calendar_entry.dart';

/// وضعیت صفحه تقویم انتشار.
class ReleaseCalendarState extends Equatable {
  const ReleaseCalendarState({
    required this.now,
    required this.start,
    required this.end,
    this.rows = const [],
    this.loading = true,
    this.failed = false,
    this.todayOnly = false,
    this.offset = 0,
  });

  final DateTime now;
  final DateTime start;
  final DateTime end;
  final List<CalendarEntry> rows;
  final bool loading;
  final bool failed;
  final bool todayOnly;
  final int offset;

  ReleaseCalendarState copyWith({
    DateTime? now,
    DateTime? start,
    DateTime? end,
    List<CalendarEntry>? rows,
    bool? loading,
    bool? failed,
    bool? todayOnly,
    int? offset,
  }) {
    return ReleaseCalendarState(
      now: now ?? this.now,
      start: start ?? this.start,
      end: end ?? this.end,
      rows: rows ?? this.rows,
      loading: loading ?? this.loading,
      failed: failed ?? this.failed,
      todayOnly: todayOnly ?? this.todayOnly,
      offset: offset ?? this.offset,
    );
  }

  @override
  List<Object?> get props => [
        now, start, end, rows, loading, failed, todayOnly, offset,
      ];
}
