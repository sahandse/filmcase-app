import 'package:injectable/injectable.dart';

import '../repository/actors_repository.dart';

/// فالو یا لغو فالوی یک بازیگر روی دستگاه.
@lazySingleton
class ToggleFollowedActorUseCase {
  ToggleFollowedActorUseCase(this._repository);

  final ActorsRepository _repository;

  Future<Set<String>> call(String name) => _repository.toggleFollow(name);
}
