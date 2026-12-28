import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/actors/domain/repository/actors_repository.dart';
import 'package:filmcase/features/actors/domain/usecases/load_actor_titles_usecase.dart';
import 'package:filmcase/features/actors/presentation/pages/actor_titles/controller/cubit/actor_titles_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockActorsRepository extends Mock implements ActorsRepository {}

void main() {
  late MockActorsRepository repository;
  late ActorTitlesCubit cubit;

  setUp(() {
    repository = MockActorsRepository();
    cubit = ActorTitlesCubit(LoadActorTitlesUseCase(repository));
  });

  tearDown(() async {
    await cubit.close();
  });

  test('open loads titles for the actor', () async {
    final title = MediaTitle(slug: 'movie', title: 'فیلم');
    when(() => repository.actorTitles('Actor A')).thenAnswer((_) async => [title]);

    await cubit.open('Actor A');

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.titles, [title]);
    expect(cubit.state.failed, isFalse);
  });

  test('load failure sets failed', () async {
    when(() => repository.actorTitles('Actor A')).thenThrow(StateError('actor'));

    await cubit.open('Actor A');

    expect(cubit.state.failed, isTrue);
    expect(cubit.state.loading, isFalse);
  });
}
