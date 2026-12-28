import 'package:injectable/injectable.dart';

import 'package:filmcase/core/models/filmcase_models.dart';

import '../../domain/repository/search_repository.dart';
import '../datasources/search_remote_datasource.dart';

@LazySingleton(as: SearchRepository)
class SearchRepositoryImpl implements SearchRepository {
  SearchRepositoryImpl(this._remote);

  final SearchRemoteDataSource _remote;

  @override
  Future<PaginatedTitles> fetchPage({String? nextUrl, String query = '', String type = ''}) =>
      _remote.fetchPage(nextUrl: nextUrl, query: query, type: type);
}
