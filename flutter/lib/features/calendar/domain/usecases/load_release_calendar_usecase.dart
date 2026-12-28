import 'package:injectable/injectable.dart';

import '../entities/calendar_entry.dart';
import '../repository/release_calendar_repository.dart';

/// دریافت ردیف‌های تقویم انتشار برای بازه داده‌شده.
@lazySingleton
class LoadReleaseCalendarUseCase {
  LoadReleaseCalendarUseCase(this._repository);

  final ReleaseCalendarRepository _repository;

  Future<List<CalendarEntry>> call(DateTime start, DateTime end) =>
      _repository.load(start, end);
}
