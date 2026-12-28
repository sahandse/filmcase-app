import 'package:filmcase/core/api/api_client.dart';
import 'package:injectable/injectable.dart';

/// خواندن داده خام تقویم انتشار از API.
@lazySingleton
class ReleaseCalendarRemoteDataSource {
  ReleaseCalendarRemoteDataSource(this._api);

  final ApiClient _api;

  Future<String> fetch({required String from, required String to}) async {
    final response = await _api.getRaw('/calendar', queryParams: {
      'from': from,
      'to': to,
    });
    if (!response.isSuccessful) throw StateError('calendar');
    return response.rawBody;
  }
}
