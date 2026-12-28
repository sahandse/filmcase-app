import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../repository/home_repository.dart';

@lazySingleton
class LoadSiteGenresUseCase {
  LoadSiteGenresUseCase(this._repository);

  final HomeRepository _repository;

  Future<List<Genre>> call() => _repository.loadSiteGenres();
}
