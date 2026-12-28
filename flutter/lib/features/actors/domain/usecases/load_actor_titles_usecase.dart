import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../repository/actors_repository.dart';

/// دریافت عنوان‌های یک بازیگر.
@lazySingleton
class LoadActorTitlesUseCase {
  LoadActorTitlesUseCase(this._repository);

  final ActorsRepository _repository;

  Future<List<MediaTitle>> call(String actorName) =>
      _repository.actorTitles(actorName);
}
