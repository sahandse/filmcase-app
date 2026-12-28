import 'package:injectable/injectable.dart';

import '../../domain/repository/detail_repository.dart';
import '../datasources/detail_remote_datasource.dart';

@LazySingleton(as: DetailRepository)
class DetailRepositoryImpl implements DetailRepository {
  DetailRepositoryImpl(this._remote);

  final DetailRemoteDataSource _remote;

  @override
  Future<Map<String, dynamic>> fetchDetail(String slug) => _remote.fetch(slug);
}
