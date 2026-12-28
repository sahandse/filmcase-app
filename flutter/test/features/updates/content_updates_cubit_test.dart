import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/updates/domain/repository/content_updates_repository.dart';
import 'package:filmcase/features/updates/domain/usecases/load_content_updates_usecase.dart';
import 'package:filmcase/features/updates/presentation/pages/content_updates/controller/cubit/content_updates_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockContentUpdatesRepository extends Mock
    implements ContentUpdatesRepository {}

void main() {
  late MockContentUpdatesRepository repository;
  late ContentUpdatesCubit cubit;

  setUp(() {
    repository = MockContentUpdatesRepository();
    cubit = ContentUpdatesCubit(LoadContentUpdatesUseCase(repository));
  });

  tearDown(() async {
    await cubit.close();
  });

  test('load emits rows and clears loading', () async {
    final title = MediaTitle(slug: 'movie', title: 'فیلم');
    when(() => repository.loadUpdates(limit: any(named: 'limit')))
        .thenAnswer((_) async => [title]);

    await cubit.load();

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.failed, isFalse);
    expect(cubit.state.rows, [title]);
  });

  test('load sets failed on error', () async {
    when(() => repository.loadUpdates(limit: any(named: 'limit')))
        .thenThrow(StateError('home'));

    await cubit.load();

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.failed, isTrue);
  });

  test('selectType updates the active filter', () {
    cubit.selectType('series');
    expect(cubit.state.type, 'series');
  });
}
