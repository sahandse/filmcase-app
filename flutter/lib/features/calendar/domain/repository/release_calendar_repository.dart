import '../entities/calendar_entry.dart';

/// قرارداد دریافت ردیف‌های تقویم انتشار در یک بازه زمانی.
abstract class ReleaseCalendarRepository {
  Future<List<CalendarEntry>> load(DateTime start, DateTime end);
}
