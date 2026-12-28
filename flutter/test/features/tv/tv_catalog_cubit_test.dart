import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/tv/domain/usecases/fetch_tv_home_usecase.dart';
import 'package:filmcase/features/tv/domain/usecases/fetch_tv_titles_usecase.dart';
import 'package:filmcase/features/tv/domain/usecases/load_tv_genres_usecase.dart';
import 'package:filmcase/features/tv/presentation/pages/tv_catalog/controller/cubit/tv_catalog_cubit.dart';
import 'package:filmcase/features/tv/presentation/pages/tv_catalog/controller/cubit/tv_catalog_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockFetchTvHomeUseCase extends Mock implements FetchTvHomeUseCase {}

class MockFetchTvTitlesUseCase extends Mock implements FetchTvTitlesUseCase {}

class MockLoadTvGenresUseCase extends Mock implements LoadTvGenresUseCase {}

void main() {
  late MockFetchTvHomeUseCase fetchHome;
  late MockFetchTvTitlesUseCase fetchTitles;
  late MockLoadTvGenresUseCase loadGenres;
  late TvCatalogCubit cubit;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    fetchHome = MockFetchTvHomeUseCase();
    fetchTitles = MockFetchTvTitlesUseCase();
    loadGenres = MockLoadTvGenresUseCase();
    when(() => loadGenres.call()).thenAnswer((_) async => const <Genre>[]);
    cubit = TvCatalogCubit(fetchHome, fetchTitles, loadGenres, prefs);
  });

  tearDown(() async {
    await cubit.close();
  });

  test('init sets home mode', () {
    cubit.init(type: '', search: false, initialQuery: '');
    expect(cubit.isHome, isTrue);
  });

  test('load genres updates state', () async {
    when(() => loadGenres.call()).thenAnswer((_) async => [Genre(id: 1, name: 'اکشن', slug: 'action')]);
    await cubit.loadGenres();
    expect(cubit.state.genres.length, 1);
  });

  test('load home success sets items', () async {
    cubit.init(type: '', search: false, initialQuery: '');
    when(() => fetchHome.call()).thenAnswer((_) async => {'banners': [], 'sections': []});
    await cubit.load();
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.error, isNull);
  });

  test('load failure sets error', () async {
    cubit.init(type: 'movie', search: false, initialQuery: '');
    when(() => fetchTitles.call(nextUrl: any(named: 'nextUrl'), type: any(named: 'type'), query: any(named: 'query'), sort: any(named: 'sort'), genreSlug: any(named: 'genreSlug'), variant: any(named: 'variant'))).thenThrow(Exception('net'));
    await cubit.load();
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.error, isNotNull);
  });
}
