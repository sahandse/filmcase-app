import 'package:filmcase/core/api/api_client.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/detail/domain/usecases/load_detail_usecase.dart';
import 'package:filmcase/features/detail/presentation/pages/detail/controller/cubit/detail_cubit.dart';
import 'package:filmcase/features/downloads/download_repository.dart';
import 'package:filmcase/features/watchlist/data/datasources/watchlist_remote_datasource.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockLoadDetailUseCase extends Mock implements LoadDetailUseCase {}

class MockDownloadRepository extends Mock implements DownloadRepository {}

class MockWatchlistRemoteDataSource extends Mock implements WatchlistRemoteDataSource {}

class MockSharedPreferences extends Mock implements SharedPreferences {}

class MockApiClient extends Mock implements ApiClient {}

void main() {
  late MockLoadDetailUseCase loadDetail;
  late MockDownloadRepository downloads;
  late MockWatchlistRemoteDataSource watchlist;
  late MockSharedPreferences prefs;
  late MockApiClient api;
  late DetailCubit cubit;

  setUp(() {
    loadDetail = MockLoadDetailUseCase();
    downloads = MockDownloadRepository();
    watchlist = MockWatchlistRemoteDataSource();
    prefs = MockSharedPreferences();
    api = MockApiClient();
    when(() => prefs.getStringList('filmcase_saved_titles')).thenReturn(const <String>[]);
    when(() => watchlist.add(any())).thenAnswer((_) async {});
    when(() => watchlist.remove(any())).thenAnswer((_) async {});
    cubit = DetailCubit(loadDetail, downloads, watchlist, prefs, api);
  });

  tearDown(() async {
    await cubit.close();
  });

  test('load success sets title', () async {
    when(() => loadDetail.call('slug')).thenAnswer((_) async => <String, dynamic>{'title': 'فیلم', 'slug': 'slug'});
    await cubit.load('slug');
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.metadata, isNotEmpty);
  });

  test('load failure sets error', () async {
    when(() => loadDetail.call('slug')).thenThrow(Exception('net'));
    await cubit.load('slug');
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.error, isNotNull);
  });

  test('setSection updates section', () {
    cubit.setSection(2);
    expect(cubit.state.section, 2);
  });
}
