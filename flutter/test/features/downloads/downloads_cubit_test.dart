import 'package:filmcase/core/models/download_models.dart';
import 'package:filmcase/features/downloads/download_repository.dart';
import 'package:filmcase/features/downloads/presentation/pages/downloads/controller/cubit/downloads_cubit.dart';
import 'package:filmcase/features/downloads/presentation/pages/downloads/controller/cubit/downloads_state.dart';
import 'package:filmcase/features/downloads/presentation/pages/downloads/controller/cubit/downloads_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockDownloadRepository extends Mock implements DownloadRepository {}

void main() {
  late MockDownloadRepository repository;
  late DownloadsCubit cubit;

  setUp(() {
    repository = MockDownloadRepository();
    when(() => repository.downloads).thenAnswer((_) => const Stream.empty());
    when(() => repository.current).thenReturn(const <DownloadEntry>[]);
    cubit = DownloadsCubit(repository);
  });

  tearDown(() async {
    await cubit.close();
  });

  test('load sets entries and clears loading', () async {
    final entry = DownloadEntry(
      id: '1',
      title: 'فیلم',
      qualityLabel: '720p',
      sourceUrl: 'https://example.com/v.mp4',
      localFilePath: '/tmp/v.mp4',
      status: DownloadStatus.completed,
      createdAtMs: 1,
    );
    when(() => repository.loadPersistedAndSync()).thenAnswer((_) async {});
    when(() => repository.current).thenReturn(<DownloadEntry>[entry]);

    await cubit.load();

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.entries.length, 1);
    expect(cubit.state.entries.first, same(entry));
  });

  test('setFilter updates filter', () {
    cubit.setFilter(DownloadListFilter.completed);
    expect(cubit.state.filter, DownloadListFilter.completed);
  });

  test('setQuery updates query', () {
    cubit.setQuery('test');
    expect(cubit.state.query, 'test');
  });
}
