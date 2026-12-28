import 'package:filmcase/core/models/filmcase_models.dart';

class SearchState {
  const SearchState({
    this.results = const <MediaTitle>[],
    this.recent = const <String>[],
    this.type = '',
    this.preset = '',
    this.audio = '',
    this.country = '',
    this.language = '',
    this.genres = const <String>{},
    this.minRating = 0,
    this.year = 0,
    this.loading = false,
    this.more = false,
    this.searched = false,
    this.error,
    this.next,
    this.visitedPages = const <String>{},
    this.generation = 0,
    this.query = '',
  });

  final List<MediaTitle> results;
  final List<String> recent;
  final String type;
  final String preset;
  final String audio;
  final String country;
  final String language;
  final Set<String> genres;
  final double minRating;
  final int year;
  final bool loading;
  final bool more;
  final bool searched;
  final String? error;
  final String? next;
  final Set<String> visitedPages;
  final int generation;
  final String query;

  SearchState copyWith({
    List<MediaTitle>? results,
    List<String>? recent,
    String? type,
    String? preset,
    String? audio,
    String? country,
    String? language,
    Set<String>? genres,
    double? minRating,
    int? year,
    bool? loading,
    bool? more,
    bool? searched,
    String? error,
    bool clearError = false,
    String? next,
    bool clearNext = false,
    Set<String>? visitedPages,
    int? generation,
    String? query,
  }) {
    return SearchState(
      results: results ?? this.results,
      recent: recent ?? this.recent,
      type: type ?? this.type,
      preset: preset ?? this.preset,
      audio: audio ?? this.audio,
      country: country ?? this.country,
      language: language ?? this.language,
      genres: genres ?? this.genres,
      minRating: minRating ?? this.minRating,
      year: year ?? this.year,
      loading: loading ?? this.loading,
      more: more ?? this.more,
      searched: searched ?? this.searched,
      error: clearError ? null : (error ?? this.error),
      next: clearNext ? null : (next ?? this.next),
      visitedPages: visitedPages ?? this.visitedPages,
      generation: generation ?? this.generation,
      query: query ?? this.query,
    );
  }
}
