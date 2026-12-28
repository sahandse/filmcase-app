import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/home/domain/usecases/load_home_feed_usecase.dart';
import 'package:filmcase/features/home/domain/usecases/load_site_genres_usecase.dart';
import 'package:filmcase/features/home/presentation/pages/home/controller/cubit/home_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockLoadHomeFeedUseCase extends Mock implements LoadHomeFeedUseCase {}

class MockLoadSiteGenresUseCase extends Mock implements LoadSiteGenresUseCase {}

void main() {
  late MockLoadHomeFeedUseCase loadFeed;
  late MockLoadSiteGenresUseCase loadGenres;
  late HomeCubit cubit;

  setUp(() {
    loadFeed = MockLoadHomeFeedUseCase();
    loadGenres = MockLoadSiteGenresUseCase();
    when(() => loadGenres.call()).thenAnswer((_) async => const <Genre>[]);
    cubit = HomeCubit(loadFeed, loadGenres);
  });

  tearDown(() async {
    await cubit.close();
  });

  test('load success sets feed', () async {
    when(() => loadFeed.call()).thenAnswer((_) async => HomeFeed());
    cubit.init();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.feed, isNotNull);
  });

  test('load failure sets error', () async {
    when(() => loadFeed.call()).thenThrow(Exception('net'));
    cubit.init();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.error, isNotNull);
  });

  test('setVariant and clearFilters', () {
    cubit.setVariant('dub');
    expect(cubit.state.variant, 'dub');
    cubit.clearFilters();
    expect(cubit.state.variant, '');
    expect(cubit.state.year, 0);
  });
}
