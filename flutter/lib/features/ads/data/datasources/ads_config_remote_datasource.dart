import 'package:filmcase/core/api/api_client.dart';
import 'package:filmcase/core/api/api_constants.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class AdsConfigRemoteDataSource {
  AdsConfigRemoteDataSource(this._api);

  final ApiClient _api;

  Future<RawApiResponse> fetchConfig(String platform) =>
      _api.getRaw('/ads/config', queryParams: {'platform': platform});
}
