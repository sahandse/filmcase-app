import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../repository/browse_repository.dart';

@lazySingleton
class FetchBrowsePageUseCase {
  FetchBrowsePageUseCase(this._repository);

  final BrowseRepository _repository;

  Future<PaginatedTitles> call({
    String? nextUrl,
    String type = '',
    String? genreSlug,
    String audio = '',
    String sort = '',
    String query = '',
  }) =>
      _repository.fetchPage(nextUrl: nextUrl, type: type, genreSlug: genreSlug, audio: audio, sort: sort, query: query);
}
