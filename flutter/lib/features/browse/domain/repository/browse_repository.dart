import 'package:filmcase/core/models/filmcase_models.dart';

import 'package:filmcase/core/models/filmcase_models.dart';

abstract class BrowseRepository {
  Future<PaginatedTitles> fetchPage({
    String? nextUrl,
    String type,
    String? genreSlug,
    String audio,
    String sort,
    String query,
  });

  Future<List<Genre>> loadGenres();
}
