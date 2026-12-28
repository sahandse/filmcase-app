import 'dart:convert';

import 'package:filmcase/core/api/api_client.dart';
import 'package:filmcase/core/api/api_constants.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class BrowseRemoteDataSource {
  BrowseRemoteDataSource(this._api);

  final ApiClient _api;

  Future<PaginatedTitles> fetchPage({
    String? nextUrl,
    String type = '',
    String? genreSlug,
    String audio = '',
    String sort = '',
    String query = '',
  }) async {
    final response = nextUrl != null
        ? await _api.getRaw(nextUrl)
        : await _api.getRaw(ApiConstants.endpointTitles, queryParams: {
            'type': type,
            if (genreSlug != null && genreSlug.isNotEmpty) 'genre': genreSlug,
            if (audio.isNotEmpty) 'variant': audio,
            if (sort == 'rating' || sort == 'updated') 'sort': sort,
            if (query.isNotEmpty) 'search': query,
            if (query.isNotEmpty) 'q': query,
          });
    if (!response.isSuccessful) throw Exception(response.errorMessage ?? 'خطای دریافت اطلاعات');
    return PaginatedTitles.fromJson(jsonDecode(response.rawBody));
  }

  Future<List<Genre>> loadGenres() async {
    try {
      final result = await _api.getRaw(ApiConstants.endpointGenres);
      if (!result.isSuccessful) return const <Genre>[];
      dynamic data = jsonDecode(result.rawBody);
      if (data is Map) data = data['data'] ?? data['genres'] ?? data['items'];
      if (data is Map) data = data['genres'] ?? data['items'];
      if (data is! List) return const <Genre>[];
      final genres = <Genre>[];
      for (final item in data) {
        if (item is Map) {
          final name = (item['name'] ?? item['title'] ?? '').toString();
          if (name.isEmpty) continue;
          genres.add(Genre(
            id: catalogueInt(item['id']) ?? 0,
            name: name,
            slug: (item['slug'] ?? item['id'])?.toString(),
          ));
        }
      }
      return genres;
    } catch (_) {
      return const <Genre>[];
    }
  }
}
