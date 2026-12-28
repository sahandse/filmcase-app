import 'package:filmcase/core/models/filmcase_models.dart';

abstract class TvCatalogRepository {
  Future<dynamic> fetchHome();
  Future<PaginatedTitles> fetchTitles({
    String? nextUrl,
    String type,
    String query,
    String sort,
    String? genreSlug,
    String variant,
  });
  Future<List<Genre>> loadGenres();
}
