import 'package:filmcase/core/models/filmcase_models.dart';

import '../entities/genre_archive_result.dart';

/// قرارداد دریافت صفحات آرشیو یک ژانر.
abstract class GenreArchiveRepository {
  Future<GenreArchiveResult> fetchPage(
    Genre genre, {
    String type = '',
    String? nextUrl,
  });
}
