import 'dart:convert';

import 'package:filmcase/core/api/api_client.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

/// دریافت تیزرها از سرور.
@lazySingleton
class ReelsRemoteDataSource {
  ReelsRemoteDataSource(this._api);

  final ApiClient _api;

  Future<List<MediaTitle>> load() async {
    final resp = await _api.getRaw('/reels', queryParams: {'limit': '15'});
    if (!resp.isSuccessful) throw StateError('reels');
    final decoded = jsonDecode(resp.rawBody);
    final raw = decoded is Map && decoded['data'] is List ? decoded['data'] as List : const [];
    return raw.whereType<Map>().map((e) => MediaTitle.fromJson(Map<String, dynamic>.from(e))).toList();
  }
}
