import 'package:filmcase/core/models/filmcase_models.dart';

abstract class AdsConfigRepository {
  Future<RawApiResponse> fetchConfig(String platform);
}
