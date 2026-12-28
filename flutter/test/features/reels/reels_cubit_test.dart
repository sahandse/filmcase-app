import 'package:filmcase/core/api/api_client.dart';

import 'package:filmcase/features/reels/presentation/pages/reels/controller/cubit/reels_cubit.dart';
import 'package:filmcase/features/reels/presentation/pages/reels/controller/cubit/reels_state.dart';
import 'package:filmcase/features/watchlist/data/datasources/watchlist_remote_datasource.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockApiClient extends Mock implements ApiClient {}

class MockSharedPreferences extends Mock implements SharedPreferences {}

class MockWatchlistRemoteDataSource extends Mock implements WatchlistRemoteDataSource {}

void main() {
  late MockApiClient api;
  late MockSharedPreferences prefs;
  late MockWatchlistRemoteDataSource watchlist;
  late ReelsCubit cubit;

  setUp(() {
    api = MockApiClient();
    prefs = MockSharedPreferences();
    watchlist = MockWatchlistRemoteDataSource();
    when(() => prefs.getStringList('filmcase_saved_titles')).thenReturn(const <String>[]);
    cubit = ReelsCubit(api, prefs, watchlist);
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
