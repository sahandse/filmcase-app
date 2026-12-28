import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../../domain/repository/ads_config_repository.dart';
import '../datasources/ads_config_remote_datasource.dart';

@LazySingleton(as: AdsConfigRepository)
class AdsConfigRepositoryImpl implements AdsConfigRepository {
  AdsConfigRepositoryImpl(this._remote);

  final AdsConfigRemoteDataSource _remote;

  @override
  Future<RawApiResponse> fetchConfig(String platform) => _remote.fetchConfig(platform);
}
