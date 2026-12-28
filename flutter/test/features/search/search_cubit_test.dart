import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/search/domain/usecases/fetch_search_page_usecase.dart';
import 'package:filmcase/features/search/domain/usecases/load_search_history_usecase.dart';
import 'package:filmcase/features/search/domain/usecases/save_search_history_usecase.dart';
import 'package:filmcase/features/search/presentation/pages/search/controller/cubit/search_cubit.dart';
import 'package:filmcase/features/search/presentation/pages/search/controller/cubit/search_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockFetchSearchPageUseCase extends Mock implements FetchSearchPageUseCase {}

class MockLoadSearchHistoryUseCase extends Mock implements LoadSearchHistoryUseCase {}

class MockSaveSearchHistoryUseCase extends Mock implements SaveSearchHistoryUseCase {}

void main() {
  late MockFetchSearchPageUseCase fetch;
  late MockLoadSearchHistoryUseCase loadHistory;
  late MockSaveSearchHistoryUseCase saveHistory;
  late SearchCubit cubit;

  setUp(() {
    fetch = MockFetchSearchPageUseCase();
    loadHistory = MockLoadSearchHistoryUseCase();
    saveHistory = MockSaveSearchHistoryUseCase();
    when(() => loadHistory.call()).thenReturn(const <String>[]);
    when(() => saveHistory.call(any())).thenAnswer((_) async {});
    cubit = SearchCubit(fetch, loadHistory, saveHistory);
  });

  tearDown(() async {
    cubit.onQueryChanged('');
    await cubit.close();
  });

  test('init loads recent history', () {
    cubit.init();
    expect(cubit.state.recent, isEmpty);
  });

  test('onQueryChanged resets results', () {
    cubit.onQueryChanged('ab');
    expect(cubit.state.results, isEmpty);
    expect(cubit.state.query, 'ab');
    expect(cubit.state.searched, isFalse);
  });

  test('search success sets results', () async {
    when(() => fetch.call(nextUrl: any(named: 'nextUrl'), query: 'ab', type: '')).thenAnswer((_) async => PaginatedTitles(items: [MediaTitle(title: 'فیلم', slug: 'x')]));
    cubit.onQueryChanged('ab');
    await cubit.search();
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.results.length, 1);
    expect(cubit.state.searched, isTrue);
  });

  test('search failure sets error', () async {
    when(() => fetch.call(nextUrl: any(named: 'nextUrl'), query: 'ab', type: '')).thenThrow(Exception('net'));
    cubit.onQueryChanged('ab');
    await cubit.search();
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.error, isNotNull);
  });

  test('clearFilters resets filter fields', () {
    cubit.setPreset('rating');
    cubit.setYear(2020);
    cubit.clearFilters();
    expect(cubit.state.preset, '');
    expect(cubit.state.year, 0);
  });
}
