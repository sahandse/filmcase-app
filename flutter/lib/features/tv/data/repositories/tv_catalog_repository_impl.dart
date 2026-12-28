import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../../domain/repository/tv_catalog_repository.dart';
import '../datasources/tv_catalog_remote_datasource.dart';

@LazySingleton(as: TvCatalogRepository)
class TvCatalogRepositoryImpl implements TvCatalogRepository {
  TvCatalogRepositoryImpl(this._remote);

  final TvCatalogRemoteDataSource _remote;

  @override
  Future<dynamic> fetchHome() => _remote.fetchHome();

  @override
  Future<PaginatedTitles> fetchTitles({
    String? nextUrl,
    String type = '',
    String query = '',
    String sort = 'updated',
    String? genreSlug,
    String variant = '',
  }) =>
      _remote.fetchTitles(nextUrl: nextUrl, type: type, query: query, sort: sort, genreSlug: genreSlug, variant: variant);

  @override
  Future<List<Genre>> loadGenres() => _remote.loadGenres();
}
