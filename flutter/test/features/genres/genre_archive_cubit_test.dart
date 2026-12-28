import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/genres/domain/entities/genre_archive_result.dart';
import 'package:filmcase/features/genres/domain/repository/genre_archive_repository.dart';
import 'package:filmcase/features/genres/domain/usecases/load_genre_archive_usecase.dart';
import 'package:filmcase/features/genres/presentation/pages/genre_archive/controller/cubit/genre_archive_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockGenreArchiveRepository extends Mock implements GenreArchiveRepository {}

void main() {
  late MockGenreArchiveRepository repository;
  late GenreArchiveCubit cubit;
  final genre = Genre(id: 1, name: 'اکشن', slug: 'action');

  setUp(() {
    repository = MockGenreArchiveRepository();
    cubit = GenreArchiveCubit(LoadGenreArchiveUseCase(repository));
  });

  tearDown(() async {
    await cubit.close();
  });

  test('open loads the first page and keeps the next url', () async {
    final title = MediaTitle(slug: 'movie', title: 'فیلم');
    when(() => repository.fetchPage(genre, type: '', nextUrl: null))
        .thenAnswer((_) async => GenreArchiveResult(
              items: [title],
              nextUrl: 'https://example.test/titles?page=2',
              total: 10,
            ));

    await cubit.open(genre);

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.items['movie'], title);
    expect(cubit.state.next, 'https://example.test/titles?page=2');
    expect(cubit.state.total, 10);
  });

  test('appending a page keeps previous items and stops on visited next url', () async {
    final first = MediaTitle(slug: 'a', title: 'A');
    final second = MediaTitle(slug: 'b', title: 'B');
    const page2 = 'https://example.test/titles?page=2';
    when(() => repository.fetchPage(genre, type: '', nextUrl: null))
        .thenAnswer((_) async =>
            GenreArchiveResult(items: [first], nextUrl: page2, total: 2));
    when(() => repository.fetchPage(genre, type: '', nextUrl: page2))
        .thenAnswer((_) async => GenreArchiveResult(
              items: [second],
              nextUrl: page2,
              total: 2,
            ));

    await cubit.open(genre);
    await cubit.load(append: true);

    expect(cubit.state.items.keys, containsAll(['a', 'b']));
    expect(cubit.state.next, isNull);
  });

  test('selectType reloads with the new type', () async {
    when(() => repository.fetchPage(genre, type: 'series', nextUrl: null))
        .thenAnswer((_) async => const GenreArchiveResult(items: []));

    await cubit.open(genre);
    await cubit.selectType('series');

    expect(cubit.state.type, 'series');
    verify(() => repository.fetchPage(genre, type: 'series', nextUrl: null)).called(1);
  });
}
