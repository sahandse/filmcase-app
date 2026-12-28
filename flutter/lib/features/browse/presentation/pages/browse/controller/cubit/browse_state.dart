import 'package:filmcase/core/models/filmcase_models.dart';

class BrowseState {
  const BrowseState({
    this.items = const <MediaTitle>[],
    this.genres = const <Genre>[],
    this.genre,
    this.audio = '',
    this.sort = 'updated',
    this.country = '',
    this.language = '',
    this.saved = const <String>{},
    this.next,
    this.error,
    this.moreError,
    this.loading = true,
    this.more = false,
    this.showSearch = false,
    this.expandedFilters = false,
    this.minYear = 0,
    this.mode = 0,
    this.minRating = 0,
    this.query = '',
    this.generation = 0,
  });

  final List<MediaTitle> items;
  final List<Genre> genres;
  final Genre? genre;
  final String audio;
  final String sort;
  final String country;
  final String language;
  final Set<String> saved;
  final String? next;
  final String? error;
  final String? moreError;
  final bool loading;
  final bool more;
  final bool showSearch;
  final bool expandedFilters;
  final int minYear;
  final int mode;
  final double minRating;
  final String query;
  final int generation;

  BrowseState copyWith({
    List<MediaTitle>? items,
    List<Genre>? genres,
    Genre? genre,
    bool clearGenre = false,
    String? audio,
    String? sort,
    String? country,
    String? language,
    Set<String>? saved,
    String? next,
    bool clearNext = false,
    String? error,
    bool clearError = false,
    String? moreError,
    bool clearMoreError = false,
    bool? loading,
    bool? more,
    bool? showSearch,
    bool? expandedFilters,
    int? minYear,
    int? mode,
    double? minRating,
    String? query,
    int? generation,
  }) {
    return BrowseState(
      items: items ?? this.items,
      genres: genres ?? this.genres,
      genre: clearGenre ? null : (genre ?? this.genre),
      audio: audio ?? this.audio,
      sort: sort ?? this.sort,
      country: country ?? this.country,
      language: language ?? this.language,
      saved: saved ?? this.saved,
      next: clearNext ? null : (next ?? this.next),
      error: clearError ? null : (error ?? this.error),
      moreError: clearMoreError ? null : (moreError ?? this.moreError),
      loading: loading ?? this.loading,
      more: more ?? this.more,
      showSearch: showSearch ?? this.showSearch,
      expandedFilters: expandedFilters ?? this.expandedFilters,
      minYear: minYear ?? this.minYear,
      mode: mode ?? this.mode,
      minRating: minRating ?? this.minRating,
      query: query ?? this.query,
      generation: generation ?? this.generation,
    );
  }
}
