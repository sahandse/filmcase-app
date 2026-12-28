import 'dart:convert';

import 'package:filmcase/core/api/api_client.dart';
import 'package:filmcase/core/api/api_constants.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class HomeRemoteDataSource {
  HomeRemoteDataSource(this._api);

  final ApiClient _api;

  Future<HomeFeed> fetchFeed() async {
    final resp = await _api.getRaw(ApiConstants.endpointHome, queryParams: const {'platform': 'app'});
    if (!resp.isSuccessful) throw Exception(resp.errorMessage ?? 'خطای دریافت اطلاعات');
    dynamic decoded;
    try {
      final s = resp.rawBody.trim();
      if (s.startsWith('{') || s.startsWith('[')) decoded = jsonDecode(s);
    } catch (_) {
      decoded = null;
    }
    return HomeFeed.fromJson(decoded);
  }
}
