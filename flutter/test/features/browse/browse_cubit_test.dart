import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/browse/domain/usecases/fetch_browse_page_usecase.dart';
import 'package:filmcase/features/browse/domain/usecases/load_browse_genres_usecase.dart';
import 'package:filmcase/features/browse/presentation/pages/browse/controller/cubit/browse_cubit.dart';
import 'package:filmcase/features/watchlist/domain/usecases/add_watchlist_item_usecase.dart';
import 'package:filmcase/features/watchlist/domain/usecases/remove_watchlist_item_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockFetchBrowsePageUseCase extends Mock implements FetchBrowsePageUseCase {}

class MockLoadBrowseGenresUseCase extends Mock implements LoadBrowseGenresUseCase {}

class MockAddWatchlistItemUseCase extends Mock implements AddWatchlistItemUseCase {}

class MockRemoveWatchlistItemUseCase extends Mock implements RemoveWatchlistItemUseCase {}

class MockSharedPreferences extends Mock implements SharedPreferences {}

void main() {
  late MockFetchBrowsePageUseCase fetch;
  late MockLoadBrowseGenresUseCase loadGenres;
  late MockSharedPreferences prefs;
  late MockAddWatchlistItemUseCase add;
  late MockRemoveWatchlistItemUseCase remove;
  late BrowseCubit cubit;

  setUp(() {
    fetch = MockFetchBrowsePageUseCase();
    loadGenres = MockLoadBrowseGenresUseCase();
    prefs = MockSharedPreferences();
    add = MockAddWatchlistItemUseCase();
    remove = MockRemoveWatchlistItemUseCase();
    when(() => prefs.getStringList('filmcase_saved_titles')).thenReturn(const <String>[]);
    when(() => loadGenres.call()).thenAnswer((_) async => const <Genre>[]);
    when(() => add.call(any())).thenAnswer((_) async {});
    when(() => remove.call(any())).thenAnswer((_) async {});
    cubit = BrowseCubit(fetch, loadGenres, prefs, add, remove);
  });

  tearDown(() async {
    await cubit.close();
  });

  test('init loads genres and items', () async {
    when(() => fetch.call(nextUrl: any(named: 'nextUrl'), type: 'movie', genreSlug: any(named: 'genreSlug'), audio: any(named: 'audio'), sort: any(named: 'sort'), query: any(named: 'query'))).thenAnswer((_) async => PaginatedTitles(items: [MediaTitle(title: 'فیلم', slug: 'x')]));
    cubit.init('movie');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(cubit.state.items.length, 1);
  });

  test('load failure sets error', () async {
    when(() => fetch.call(nextUrl: any(named: 'nextUrl'), type: 'movie', genreSlug: any(named: 'genreSlug'), audio: any(named: 'audio'), sort: any(named: 'sort'), query: any(named: 'query'))).thenThrow(Exception('net'));
    cubit.init('movie');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(cubit.state.error, isNotNull);
  });

  test('setMode updates mode', () {
    cubit.setMode(2);
    expect(cubit.state.mode, 2);
  });

  test('setMinRating updates state', () {
    cubit.setMinRating(8);
    expect(cubit.state.minRating, 8);
  });
}
