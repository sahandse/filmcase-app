import 'package:injectable/injectable.dart';

import '../entities/actors_snapshot.dart';
import '../repository/actors_repository.dart';

/// بارگذاری فهرست بازیگران و وضعیت فالو.
@lazySingleton
class LoadActorsUseCase {
  LoadActorsUseCase(this._repository);

  final ActorsRepository _repository;

  Future<ActorsSnapshot> call() => _repository.load();
}
