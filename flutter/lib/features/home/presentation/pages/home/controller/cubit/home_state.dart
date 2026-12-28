import 'package:filmcase/core/models/filmcase_models.dart';

class HomeState {
  const HomeState({
    this.feed,
    this.siteGenres = const <Genre>[],
    this.genreError = false,
    this.error,
    this.loading = true,
    this.variant = '',
    this.year = 0,
    this.genreGeneration = 0,
  });

  final HomeFeed? feed;
  final List<Genre> siteGenres;
  final bool genreError;
  final String? error;
  final bool loading;
  final String variant;
  final int year;
  final int genreGeneration;

  HomeState copyWith({
    HomeFeed? feed,
    List<Genre>? siteGenres,
    bool? genreError,
    String? error,
    bool clearError = false,
    bool? loading,
    String? variant,
    int? year,
    int? genreGeneration,
  }) {
    return HomeState(
      feed: feed ?? this.feed,
      siteGenres: siteGenres ?? this.siteGenres,
      genreError: genreError ?? this.genreError,
      error: clearError ? null : (error ?? this.error),
      loading: loading ?? this.loading,
      variant: variant ?? this.variant,
      year: year ?? this.year,
      genreGeneration: genreGeneration ?? this.genreGeneration,
    );
  }
}
