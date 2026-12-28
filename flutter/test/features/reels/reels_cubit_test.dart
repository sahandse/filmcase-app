import 'package:filmcase/core/api/api_client.dart';

import 'package:filmcase/features/reels/presentation/pages/reels/controller/cubit/reels_cubit.dart';
import 'package:filmcase/features/reels/presentation/pages/reels/controller/cubit/reels_state.dart';
import 'package:filmcase/features/watchlist/domain/usecases/add_watchlist_item_usecase.dart';
import 'package:filmcase/features/watchlist/domain/usecases/remove_watchlist_item_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockApiClient extends Mock implements ApiClient {}

class MockSharedPreferences extends Mock implements SharedPreferences {}

class MockAddWatchlistItemUseCase extends Mock implements AddWatchlistItemUseCase {}

class MockRemoveWatchlistItemUseCase extends Mock implements RemoveWatchlistItemUseCase {}

void main() {
  late MockApiClient api;
  late MockSharedPreferences prefs;
  late MockAddWatchlistItemUseCase add;
  late MockRemoveWatchlistItemUseCase remove;
  late ReelsCubit cubit;

  setUp(() {
    api = MockApiClient();
    prefs = MockSharedPreferences();
    add = MockAddWatchlistItemUseCase();
    remove = MockRemoveWatchlistItemUseCase();
    when(() => prefs.getStringList('filmcase_saved_titles')).thenReturn(const <String>[]);
    when(() => add.call(any())).thenAnswer((_) async {});
    when(() => remove.call(any())).thenAnswer((_) async {});
    cubit = ReelsCubit(api, prefs, add, remove);
  });

  tearDown(() async {
    await cubit.close();
  });

  test('load sets failed when response unsuccessful', () async {
    when(() => api.getRaw('/reels', queryParams: {'limit': '15'}))
        .thenThrow(Exception('network'));
    await cubit.load();
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.failed, isTrue);
    expect(cubit.state.reels, isEmpty);
  });

  test('setIndex updates index', () {
    cubit.setIndex(2);
    expect(cubit.state.index, 2);
  });
}
