import 'package:filmcase/features/actors/domain/entities/actor.dart';
import 'package:filmcase/features/actors/domain/entities/actors_snapshot.dart';
import 'package:filmcase/features/actors/domain/repository/actors_repository.dart';
import 'package:filmcase/features/actors/domain/usecases/load_actors_usecase.dart';
import 'package:filmcase/features/actors/domain/usecases/toggle_followed_actor_usecase.dart';
import 'package:filmcase/features/actors/presentation/pages/actors/controller/cubit/actors_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockActorsRepository extends Mock implements ActorsRepository {}

void main() {
  late MockActorsRepository repository;
  late ActorsCubit cubit;

  const actorA = Actor(name: 'Actor A', photoUrl: '', bio: '', titleCount: 2);
  const actorB = Actor(name: 'Actor B', photoUrl: '', bio: '', titleCount: 1);

  setUp(() {
    repository = MockActorsRepository();
    cubit = ActorsCubit(
      LoadActorsUseCase(repository),
      ToggleFollowedActorUseCase(repository),
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  test('load emits actors and followed names', () async {
    when(() => repository.load()).thenAnswer(
      (_) async => const ActorsSnapshot(actors: [actorA, actorB], followed: {'Actor A'}),
    );

    await cubit.load();

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.actors, [actorA, actorB]);
    expect(cubit.state.followed, contains('Actor A'));
  });

  test('load failure sets failed', () async {
    when(() => repository.load()).thenThrow(StateError('actors'));

    await cubit.load();

    expect(cubit.state.failed, isTrue);
    expect(cubit.state.loading, isFalse);
  });

  test('setQuery filters visible actors by name', () async {
    when(() => repository.load()).thenAnswer(
      (_) async => const ActorsSnapshot(actors: [actorA, actorB]),
    );
    await cubit.load();

    cubit.setQuery('actor b');

    expect(cubit.state.visible, [actorB]);
  });

  test('toggleFollow updates the followed set', () async {
    when(() => repository.toggleFollow('Actor B'))
        .thenAnswer((_) async => {'Actor B'});

    await cubit.toggleFollow('Actor B');

    expect(cubit.state.followed, {'Actor B'});
  });
}
