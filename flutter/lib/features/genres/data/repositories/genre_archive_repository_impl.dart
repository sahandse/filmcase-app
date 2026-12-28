import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/genre_archive_result.dart';
import '../../domain/repository/genre_archive_repository.dart';
import '../datasources/genre_catalogue.dart';

/// پیاده‌سازی آرشیو ژانر روی سرویس GenreCatalogue.
@LazySingleton(as: GenreArchiveRepository)
class GenreArchiveRepositoryImpl implements GenreArchiveRepository {
  GenreArchiveRepositoryImpl(this._catalogue);

  final GenreCatalogue _catalogue;

  @override
  Future<GenreArchiveResult> fetchPage(
    Genre genre, {
    String type = '',
    String? nextUrl,
  }) async {
    final page = await _catalogue.page(genre, type: type, next: nextUrl);
    final items =
        page.items.where((title) => GenreCatalogue.matches(title, genre)).toList();
    return GenreArchiveResult(
      items: items,
      nextUrl: GenreCatalogue.nextUrl(page.nextPageUrl),
      total: page.total,
    );
  }
}
