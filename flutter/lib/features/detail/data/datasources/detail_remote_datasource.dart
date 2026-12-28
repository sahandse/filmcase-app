import 'dart:convert';

import 'package:filmcase/core/api/api_client.dart';
import 'package:filmcase/core/api/api_constants.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class DetailRemoteDataSource {
  DetailRemoteDataSource(this._api);

  final ApiClient _api;

  Future<Map<String, dynamic>> fetch(String slug) async {
    final resp = await _api.getRaw('/titles/${Uri.encodeComponent(slug)}');
    if (!resp.isSuccessful) throw Exception(resp.errorMessage ?? 'خطای دریافت اطلاعات');
    dynamic decoded;
    try {
      final s = resp.rawBody.trim();
      if (s.startsWith('{') || s.startsWith('[')) decoded = jsonDecode(s);
    } catch (_) {
      decoded = null;
    }
    if (decoded is Map) {
      final map = Map<String, dynamic>.from(decoded);
      final data = map['data'] is Map ? Map<String, dynamic>.from(map['data'] as Map) : map;
      final item = data['title'] is Map ? Map<String, dynamic>.from(data['title'] as Map) : data;
      return item;
    }
    return <String, dynamic>{};
  }
}
