import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../repository/tv_catalog_repository.dart';

@lazySingleton
class LoadTvGenresUseCase {
  LoadTvGenresUseCase(this._repository);

  final TvCatalogRepository _repository;

  Future<List<Genre>> call() => _repository.loadGenres();
}
