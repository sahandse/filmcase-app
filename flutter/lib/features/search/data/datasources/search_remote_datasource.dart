import 'dart:convert';

import 'package:filmcase/core/api/api_client.dart';
import 'package:filmcase/core/api/api_constants.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class SearchRemoteDataSource {
  SearchRemoteDataSource(this._api);

  final ApiClient _api;

  Future<PaginatedTitles> fetchPage({
    String? nextUrl,
    String query = '',
    String type = '',
  }) async {
    final response = nextUrl != null
        ? await _api.getRaw(nextUrl)
        : await _api.getRaw(ApiConstants.endpointTitles, queryParams: {
            'q': query,
            if (type.isNotEmpty) 'type': type,
          });
    if (!response.isSuccessful) throw Exception('خطای جستجو');
    return PaginatedTitles.fromJson(jsonDecode(response.rawBody));
  }
}
