import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../repository/search_repository.dart';

@lazySingleton
class FetchSearchPageUseCase {
  FetchSearchPageUseCase(this._repository);

  final SearchRepository _repository;

  Future<PaginatedTitles> call({String? nextUrl, String query = '', String type = ''}) =>
      _repository.fetchPage(nextUrl: nextUrl, query: query, type: type);
}
