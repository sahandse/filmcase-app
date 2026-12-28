import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../entities/genre_archive_result.dart';
import '../repository/genre_archive_repository.dart';

/// دریافت یک صفحه از آرشیو ژانر.
@lazySingleton
class LoadGenreArchiveUseCase {
  LoadGenreArchiveUseCase(this._repository);

  final GenreArchiveRepository _repository;

  Future<GenreArchiveResult> call(
    Genre genre, {
    String type = '',
    String? nextUrl,
  }) =>
      _repository.fetchPage(genre, type: type, nextUrl: nextUrl);
}
