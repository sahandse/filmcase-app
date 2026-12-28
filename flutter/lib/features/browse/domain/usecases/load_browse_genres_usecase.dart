import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../repository/browse_repository.dart';

@lazySingleton
class LoadBrowseGenresUseCase {
  LoadBrowseGenresUseCase(this._repository);

  final BrowseRepository _repository;

  Future<List<Genre>> call() => _repository.loadGenres();
}
