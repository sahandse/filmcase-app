import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/reels/domain/usecases/load_reels_usecase.dart';
import 'package:filmcase/features/reels/presentation/pages/reels/controller/cubit/reels_cubit.dart';
import 'package:filmcase/features/reels/presentation/pages/reels/controller/cubit/reels_state.dart';
import 'package:filmcase/features/watchlist/domain/usecases/add_watchlist_item_usecase.dart';
import 'package:filmcase/features/watchlist/domain/usecases/remove_watchlist_item_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockLoadReelsUseCase extends Mock implements LoadReelsUseCase {}

class MockAddWatchlistItemUseCase extends Mock implements AddWatchlistItemUseCase {}

class MockRemoveWatchlistItemUseCase extends Mock implements RemoveWatchlistItemUseCase {}

class MockSharedPreferences extends Mock implements SharedPreferences {}

void main() {
  late MockLoadReelsUseCase loadReels;
  late MockSharedPreferences prefs;
  late MockAddWatchlistItemUseCase add;
  late MockRemoveWatchlistItemUseCase remove;
  late ReelsCubit cubit;

  setUp(() {
    loadReels = MockLoadReelsUseCase();
    prefs = MockSharedPreferences();
    add = MockAddWatchlistItemUseCase();
    remove = MockRemoveWatchlistItemUseCase();
    when(() => prefs.getStringList('filmcase_saved_titles')).thenReturn(const <String>[]);
    when(() => add.call(any())).thenAnswer((_) async {});
    when(() => remove.call(any())).thenAnswer((_) async {});
    cubit = ReelsCubit(loadReels, prefs, add, remove);
  });

  tearDown(() async {
    await cubit.close();
  });

  test('load sets failed when usecase throws', () async {
    when(() => loadReels.call()).thenThrow(Exception('network'));
    await cubit.load();
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.failed, isTrue);
    expect(cubit.state.reels, isEmpty);
  });

  test('load sets reels when usecase returns items', () async {
    final title = MediaTitle(slug: 'x', title: 'فیلم', trailerUrl: 'https://example.com/t.mp4');
    when(() => loadReels.call()).thenAnswer((_) async => <MediaTitle>[title]);
    await cubit.load();
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.failed, isFalse);
    expect(cubit.state.reels.length, 1);
  });

  test('setIndex updates index', () {
    cubit.setIndex(2);
    expect(cubit.state.index, 2);
  });
}
