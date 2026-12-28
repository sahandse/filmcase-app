import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../../domain/repository/browse_repository.dart';
import '../datasources/browse_remote_datasource.dart';

@LazySingleton(as: BrowseRepository)
class BrowseRepositoryImpl implements BrowseRepository {
  BrowseRepositoryImpl(this._remote);

  final BrowseRemoteDataSource _remote;

  @override
  Future<PaginatedTitles> fetchPage({
    String? nextUrl,
    String type = '',
    String? genreSlug,
    String audio = '',
    String sort = '',
    String query = '',
  }) =>
      _remote.fetchPage(nextUrl: nextUrl, type: type, genreSlug: genreSlug, audio: audio, sort: sort, query: query);

  @override
  Future<List<Genre>> loadGenres() => _remote.loadGenres();
}
