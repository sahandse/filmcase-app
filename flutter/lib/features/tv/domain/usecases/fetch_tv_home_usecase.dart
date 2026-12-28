import 'package:injectable/injectable.dart';

import '../repository/tv_catalog_repository.dart';

@lazySingleton
class FetchTvHomeUseCase {
  FetchTvHomeUseCase(this._repository);

  final TvCatalogRepository _repository;

  Future<dynamic> call() => _repository.fetchHome();
}
