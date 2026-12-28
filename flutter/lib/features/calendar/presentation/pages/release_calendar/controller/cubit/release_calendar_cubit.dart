import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/features/calendar/domain/usecases/load_release_calendar_usecase.dart';
import 'package:filmcase/features/calendar/release_calendar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'release_calendar_state.dart';

/// مدیریت وضعیت صفحه تقویم انتشار.
@injectable
class ReleaseCalendarCubit extends Cubit<ReleaseCalendarState> {
  ReleaseCalendarCubit(this._load)
      : super(ReleaseCalendarState(
          now: calendarDay(DateTime.now()),
          start: calendarDay(DateTime.now()),
          end: calendarDay(DateTime.now()),
        ));

  final LoadReleaseCalendarUseCase _load;
  int _generation = 0;

  DateTime _weekStart(DateTime now, int offset) => DateTime(
        now.year,
        now.month,
        now.day - ((now.weekday + 1) % 7) + 7 * offset,
      );

  Future<void> load() async {
    if (FamilyMode.enabled.value) return;
    final generation = ++_generation;
    final now = calendarDay(DateTime.now());
    final start = state.todayOnly ? now : _weekStart(now, state.offset);
    final end = state.todayOnly
        ? now
        : DateTime(start.year, start.month, start.day + 6);
    emit(state.copyWith(
      loading: true,
      failed: false,
      now: now,
      start: start,
      end: end,
    ));
    try {
      final rows = await _load(start, end);
      if (isClosed || generation != _generation || FamilyMode.enabled.value) {
        return;
      }
      emit(state.copyWith(rows: rows, loading: false));
    } catch (_) {
      if (isClosed || generation != _generation) return;
      emit(state.copyWith(failed: true, loading: false));
    }
  }

  Future<void> previousWeek() async {
    emit(state.copyWith(todayOnly: false, offset: state.offset - 1));
    await load();
  }

  Future<void> thisWeek() async {
    emit(state.copyWith(todayOnly: false, offset: 0));
    await load();
  }

  Future<void> today() async {
    emit(state.copyWith(todayOnly: true));
    await load();
  }

  Future<void> nextWeek() async {
    emit(state.copyWith(todayOnly: false, offset: state.offset + 1));
    await load();
  }
}
