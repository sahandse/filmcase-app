import 'dart:async';

import 'package:filmcase/features/history/domain/entities/watch_history_entry.dart';
import 'package:filmcase/features/library/domain/entities/library_snapshot.dart';
import 'package:filmcase/features/library/domain/repository/library_repository.dart';
import 'package:filmcase/features/library/domain/usecases/load_personal_library_usecase.dart';
import 'package:filmcase/features/library/domain/usecases/watch_library_changes_usecase.dart';
import 'package:filmcase/features/library/presentation/pages/personal_library/controller/cubit/personal_library_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockLibraryRepository extends Mock implements LibraryRepository {}

void main() {
  late MockLibraryRepository repository;
  late StreamController<void> changes;

  setUp(() {
    repository = MockLibraryRepository();
    changes = StreamController<void>.broadcast();
    when(() => repository.changes).thenAnswer((_) => changes.stream);
  });

  tearDown(() async {
    await changes.close();
  });

  PersonalLibraryCubit buildCubit() => PersonalLibraryCubit(
        LoadPersonalLibraryUseCase(repository),
        WatchLibraryChangesUseCase(repository),
      );

  test('load emits entries, saved count and tabs split rows', () async {
    final active = const WatchHistoryEntry(
      key: 'a', slug: 'a', title: 'A', poster: '', progress: .5, completed: false,
    );
    final done = const WatchHistoryEntry(
      key: 'b', slug: 'b', title: 'B', poster: '', progress: 1, completed: true,
    );
    when(() => repository.load()).thenAnswer(
      (_) async => LibrarySnapshot(entries: [active, done], savedCount: 3),
    );

    final cubit = buildCubit();
    addTearDown(cubit.close);
    await cubit.load();

    expect(cubit.state.savedCount, 3);
    expect(cubit.state.rows, [done]);
    cubit.selectActive();
    expect(cubit.state.rows, [active]);
    cubit.selectFinished();
    expect(cubit.state.rows, [done]);
  });

  test('library changes reload the snapshot', () async {
    var calls = 0;
    when(() => repository.load()).thenAnswer((_) async {
      calls++;
      return LibrarySnapshot(savedCount: calls);
    });

    final cubit = buildCubit();
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.savedCount, 1);

    changes.add(null);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.savedCount, 2);
  });
}
