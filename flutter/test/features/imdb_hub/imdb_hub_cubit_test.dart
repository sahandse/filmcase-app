import 'package:filmcase/features/imdb_hub/domain/repository/imdb_hub_repository.dart';
import 'package:filmcase/features/imdb_hub/domain/usecases/load_imdb_hub_usecase.dart';
import 'package:filmcase/features/imdb_hub/presentation/pages/imdb_hub/controller/cubit/imdb_hub_cubit.dart';
import 'package:filmcase/features/imdb_hub/presentation/pages/imdb_hub/controller/cubit/imdb_hub_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockLoadImdbHubUseCase extends Mock implements LoadImdbHubUseCase {}

void main() {
  late MockLoadImdbHubUseCase load;
  late ImdbHubCubit cubit;

  setUp(() {
    load = MockLoadImdbHubUseCase();
    cubit = ImdbHubCubit(load);
  });

  tearDown(() async {
    await cubit.close();
  });

  test('load success sets rows and clears loading', () async {
    when(() => load.call(0, refresh: false)).thenAnswer((_) async => const ImdbHubResult(rows: [{'title': 'X'}], cached: false, updated: null));
    await cubit.load();
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.rows.length, 1);
    expect(cubit.state.error, isNull);
  });

  test('load failure sets error when no cached rows', () async {
    when(() => load.call(0, refresh: false)).thenAnswer((_) async => const ImdbHubResult(rows: [], cached: false, updated: null));
    await cubit.load();
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.error, isNotNull);
  });

  test('setTab changes tab and triggers load', () async {
    when(() => load.call(any(), refresh: false)).thenAnswer((_) async => const ImdbHubResult(rows: [], cached: false, updated: null));
    cubit.setTab(2);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.tab, 2);
  });

  test('setCalendarQuery updates state', () {
    cubit.setCalendarQuery('dune');
    expect(cubit.state.calendarQuery, 'dune');
  });
}
