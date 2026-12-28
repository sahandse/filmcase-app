import 'package:filmcase/core/api/api_client.dart';
import 'package:filmcase/core/api/api_constants.dart';
import 'package:injectable/injectable.dart';

/// خواندن تنظیمات اپلیکیشن از API در زمان شروع برنامه.
@lazySingleton
class SplashRemoteDataSource {
  SplashRemoteDataSource(this._api);

  final ApiClient _api;

  Future<String> fetchAppConfigRaw() async {
    final response = await _api.getRaw(ApiConstants.endpointAppConfig);
    if (!response.isSuccessful) {
      throw Exception(response.errorMessage ?? 'خطا در دریافت تنظیمات');
    }
    return response.rawBody;
  }
}
