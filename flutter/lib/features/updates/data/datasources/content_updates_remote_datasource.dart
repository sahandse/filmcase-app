import 'package:filmcase/core/api/api_client.dart';
import 'package:filmcase/core/api/api_constants.dart';
import 'package:injectable/injectable.dart';

/// خواندن داده خام خانه برای استخراج عناوین بروزرسانی‌شده.
@lazySingleton
class ContentUpdatesRemoteDataSource {
  ContentUpdatesRemoteDataSource(this._api);

  final ApiClient _api;

  Future<String> fetchHomeRaw() async {
    final response = await _api.getRaw(ApiConstants.endpointHome);
    if (!response.isSuccessful) throw StateError('home');
    return response.rawBody;
  }
}
