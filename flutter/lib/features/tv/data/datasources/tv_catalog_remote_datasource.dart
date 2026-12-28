import 'dart:convert';

import 'package:filmcase/core/api/api_client.dart';
import 'package:filmcase/core/api/api_constants.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class TvCatalogRemoteDataSource {
  TvCatalogRemoteDataSource(this._api);

  final ApiClient _api;

  Future<dynamic> fetchHome() async {
    final response = await _api.getRaw(ApiConstants.endpointHome, queryParams: const {'platform': 'tv'});
    if (!response.isSuccessful) throw StateError('request');
    return jsonDecode(response.rawBody);
  }

  Future<PaginatedTitles> fetchTitles({
    String? nextUrl,
    String type = '',
    String query = '',
    String sort = 'updated',
    String? genreSlug,
    String variant = '',
  }) async {
    final response = nextUrl != null
        ? await _api.getRaw(nextUrl)
        : await _api.getRaw(ApiConstants.endpointTitles, queryParams: {
            if (type.isNotEmpty) 'type': type,
            if (query.trim().isNotEmpty) 'q': query.trim(),
            if (query.trim().isNotEmpty) 'search': query.trim(),
            'sort': sort,
            if (genreSlug != null && genreSlug.isNotEmpty) 'genre': genreSlug,
            if (variant.isNotEmpty) 'variant': variant,
          });
    if (!response.isSuccessful) throw StateError('request');
    return PaginatedTitles.fromJson(jsonDecode(response.rawBody));
  }

  Future<List<Genre>> loadGenres() async {
    final result = await _api.getRaw(ApiConstants.endpointGenres);
    if (!result.isSuccessful) return const <Genre>[];
    dynamic data = jsonDecode(result.rawBody);
    for (var i = 0; i < 3 && data is Map; i++) {
      data = data['data'] ?? data['genres'] ?? data['items'];
    }
    if (data is! List) return const <Genre>[];
    final genres = <Genre>[];
    for (final item in data.whereType<Map>()) {
      final g = Genre.fromJson(Map<String, dynamic>.from(item));
      if (g.name.isNotEmpty) genres.add(g);
    }
    return genres;
  }
}
