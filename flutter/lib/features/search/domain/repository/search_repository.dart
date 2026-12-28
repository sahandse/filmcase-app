import 'package:filmcase/core/models/filmcase_models.dart';

abstract class SearchRepository {
  Future<PaginatedTitles> fetchPage({String? nextUrl, String query, String type});
}
