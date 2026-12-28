import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../repository/tv_catalog_repository.dart';

@lazySingleton
class FetchTvTitlesUseCase {
  FetchTvTitlesUseCase(this._repository);

  final TvCatalogRepository _repository;

  Future<PaginatedTitles> call({
    String? nextUrl,
    String type = '',
    String query = '',
    String sort = 'updated',
    String? genreSlug,
    String variant = '',
  }) =>
      _repository.fetchTitles(nextUrl: nextUrl, type: type, query: query, sort: sort, genreSlug: genreSlug, variant: variant);
}
