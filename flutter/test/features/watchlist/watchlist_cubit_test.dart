import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/watchlist/domain/entities/watchlist_snapshot.dart';
import 'package:filmcase/features/watchlist/domain/repository/watchlist_repository.dart';
import 'package:filmcase/features/watchlist/domain/usecases/load_watchlist_usecase.dart';
import 'package:filmcase/features/watchlist/domain/usecases/remove_watchlist_item_usecase.dart';
import 'package:filmcase/features/watchlist/presentation/pages/watchlist/controller/cubit/watchlist_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockWatchlistRepository extends Mock implements WatchlistRepository {}

void main() {
  late MockWatchlistRepository repository;
  late WatchlistCubit cubit;

  setUp(() {
    repository = MockWatchlistRepository();
    cubit = WatchlistCubit(
      LoadWatchlistUseCase(repository),
      RemoveWatchlistItemUseCase(repository),
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  test('load emits titles and signed-in state', () async {
    final title = MediaTitle(slug: 'movie', title: 'فیلم');
    when(() => repository.load()).thenAnswer(
      (_) async => WatchlistSnapshot(
        signedIn: true,
        keys: ['movie'],
        titles: {'movie': title},
      ),
    );

    await cubit.load();

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.signedIn, isTrue);
    expect(cubit.state.keys, ['movie']);
    expect(cubit.state.titles['movie'], title);
    expect(cubit.state.failed, isEmpty);
  });

  test('remove deletes the key from state', () async {
    final title = MediaTitle(slug: 'movie', title: 'فیلم');
    when(() => repository.load()).thenAnswer(
      (_) async => WatchlistSnapshot(
        keys: ['movie', 'other'],
        titles: {'movie': title, 'other': title},
        failed: {'movie'},
      ),
    );
    when(() => repository.remove('movie')).thenAnswer((_) async {});

    await cubit.load();
    await cubit.remove('movie');

    expect(cubit.state.keys, ['other']);
    expect(cubit.state.titles.containsKey('movie'), isFalse);
    expect(cubit.state.failed.contains('movie'), isFalse);
    verify(() => repository.remove('movie')).called(1);
  });

  test('selectTab updates the active tab', () {
    cubit.selectTab(1);
    expect(cubit.state.tab, 1);
    cubit.selectTab(1);
    expect(cubit.state.tab, 1);
  });
}
