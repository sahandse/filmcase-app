import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../repository/ads_config_repository.dart';

@lazySingleton
class LoadAdsConfigUseCase {
  LoadAdsConfigUseCase(this._repository);

  final AdsConfigRepository _repository;

  Future<RawApiResponse> call(String platform) => _repository.fetchConfig(platform);
}
