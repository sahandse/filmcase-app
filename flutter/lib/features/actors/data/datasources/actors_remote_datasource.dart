import 'dart:convert';

import 'package:filmcase/core/api/api_client.dart';
import 'package:injectable/injectable.dart';

/// خواندن فهرست بازیگران و آثار هر بازیگر از API.
@lazySingleton
class ActorsRemoteDataSource {
  ActorsRemoteDataSource(this._api);

  final ApiClient _api;

  Future<List<Map<String, dynamic>>> fetchActors() async {
    final resp = await _api.getRaw('/actors', queryParams: {'limit': '60'});
    if (!resp.isSuccessful) throw StateError('actors');
    final decoded = jsonDecode(resp.rawBody);
    final raw =
        decoded is Map && decoded['data'] is List ? decoded['data'] as List : const [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<List<Map<String, dynamic>>> fetchActorTitles(String actorName) async {
    final resp = await _api.getRaw(
      '/actors/${Uri.encodeComponent(actorName)}/titles',
    );
    if (!resp.isSuccessful) throw StateError('actor titles');
    final decoded = jsonDecode(resp.rawBody);
    final raw =
        decoded is Map && decoded['data'] is List ? decoded['data'] as List : const [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }
}
