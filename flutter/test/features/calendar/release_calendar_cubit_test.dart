import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/calendar/domain/entities/calendar_entry.dart';
import 'package:filmcase/features/calendar/domain/repository/release_calendar_repository.dart';
import 'package:filmcase/features/calendar/domain/usecases/load_release_calendar_usecase.dart';
import 'package:filmcase/features/calendar/presentation/pages/release_calendar/controller/cubit/release_calendar_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockReleaseCalendarRepository extends Mock
    implements ReleaseCalendarRepository {}

void main() {
  late MockReleaseCalendarRepository repository;
  late ReleaseCalendarCubit cubit;

  setUp(() {
    repository = MockReleaseCalendarRepository();
    cubit = ReleaseCalendarCubit(LoadReleaseCalendarUseCase(repository));
  });

  tearDown(() async {
    await cubit.close();
  });

  test('load requests the current week range and emits rows', () async {
    final entry = CalendarEntry(
      date: DateTime(2026, 12, 28),
      title: MediaTitle(slug: 'movie', title: 'فیلم'),
      subtitle: 'فیلم',
      poster: null,
      available: true,
    );
    when(() => repository.load(any(), any())).thenAnswer((_) async => [entry]);

    await cubit.load();

    final captured = verify(() => repository.load(captureAny(), captureAny())).captured;
    final start = captured[0] as DateTime;
    final end = captured[1] as DateTime;
    expect(end.difference(start).inDays, 6);
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.rows, [entry]);
  });

  test('today requests only today', () async {
    when(() => repository.load(any(), any())).thenAnswer((_) async => []);

    await cubit.today();

    final captured = verify(() => repository.load(captureAny(), captureAny())).captured;
    expect(captured[0], captured[1]);
    expect(cubit.state.todayOnly, isTrue);
  });

  test('week navigation moves offset and clears todayOnly', () async {
    when(() => repository.load(any(), any())).thenAnswer((_) async => []);

    await cubit.today();
    await cubit.nextWeek();
    expect(cubit.state.todayOnly, isFalse);
    expect(cubit.state.offset, 1);

    await cubit.previousWeek();
    expect(cubit.state.offset, 0);

    await cubit.previousWeek();
    expect(cubit.state.offset, -1);

    await cubit.thisWeek();
    expect(cubit.state.offset, 0);
  });

  test('load failure sets failed and clears loading', () async {
    when(() => repository.load(any(), any())).thenThrow(StateError('calendar'));

    await cubit.load();

    expect(cubit.state.failed, isTrue);
    expect(cubit.state.loading, isFalse);
  });
}
