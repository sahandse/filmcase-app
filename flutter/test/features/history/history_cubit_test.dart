import 'dart:async';

import 'package:filmcase/features/history/domain/entities/watch_history_entry.dart';
import 'package:filmcase/features/history/domain/repository/history_repository.dart';
import 'package:filmcase/features/history/domain/usecases/clear_watch_history_usecase.dart';
import 'package:filmcase/features/history/domain/usecases/load_watch_history_usecase.dart';
import 'package:filmcase/features/history/domain/usecases/remove_watch_history_entry_usecase.dart';
import 'package:filmcase/features/history/domain/usecases/watch_history_changes_usecase.dart';
import 'package:filmcase/features/history/presentation/pages/history/controller/cubit/history_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockHistoryRepository extends Mock implements HistoryRepository {}

void main() {
  late MockHistoryRepository repository;
  late StreamController<void> changes;

  setUp(() {
    repository = MockHistoryRepository();
    changes = StreamController<void>.broadcast();
    when(() => repository.changes).thenAnswer((_) => changes.stream);
  });

  tearDown(() async {
    await changes.close();
  });

  HistoryCubit buildCubit() => HistoryCubit(
        LoadWatchHistoryUseCase(repository),
        RemoveWatchHistoryEntryUseCase(repository),
        ClearWatchHistoryUseCase(repository),
        WatchHistoryChangesUseCase(repository),
      );

  test('load emits entries and filters unfinished ones', () async {
    final active = const WatchHistoryEntry(
      key: 'a', slug: 'a', title: 'A', poster: '', progress: .4, completed: false,
    );
    final done = const WatchHistoryEntry(
      key: 'b', slug: 'b', title: 'B', poster: '', progress: 1, completed: true,
    );
    when(() => repository.entries()).thenAnswer((_) async => [active, done]);

    final cubit = buildCubit();
    addTearDown(cubit.close);
    await cubit.load();

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.entries, [active, done]);
    cubit.selectFilter(true);
    expect(cubit.state.visibleEntries, [active]);
  });

  test('remove and clear call the repository', () async {
    when(() => repository.entries()).thenAnswer((_) async => []);
    when(() => repository.remove('a')).thenAnswer((_) async {});
    when(() => repository.clear()).thenAnswer((_) async {});

    final cubit = buildCubit();
    addTearDown(cubit.close);
    await cubit.remove('a');
    await cubit.clear();

    verify(() => repository.remove('a')).called(1);
    verify(() => repository.clear()).called(1);
  });

  test('history changes reload entries', () async {
    var calls = 0;
    when(() => repository.entries()).thenAnswer((_) async {
      calls++;
      return [
        WatchHistoryEntry(
          key: 'k$calls', slug: 'k$calls', title: 'T', poster: '',
          progress: 0, completed: false,
        ),
      ];
    });

    final cubit = buildCubit();
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.entries.single.key, 'k1');

    changes.add(null);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.entries.single.key, 'k2');
  });
}
