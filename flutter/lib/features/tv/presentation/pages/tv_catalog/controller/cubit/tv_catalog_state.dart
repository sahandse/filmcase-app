import 'package:filmcase/core/models/filmcase_models.dart';

class TvCatalogState {
  const TvCatalogState({
    this.items = const <MediaTitle>[],
    this.sections = const <HomeSection>[],
    this.featured = const <MediaTitle>[],
    this.slides = const <MediaTitle>[],
    this.heroBanners = const <HomeHeroBanner>[],
    this.genres = const <Genre>[],
    this.loading = false,
    this.more = false,
    this.error,
    this.next,
    this.genre,
  });

  final List<MediaTitle> items;
  final List<HomeSection> sections;
  final List<MediaTitle> featured;
  final List<MediaTitle> slides;
  final List<HomeHeroBanner> heroBanners;
  final List<Genre> genres;
  final bool loading;
  final bool more;
  final String? error;
  final String? next;
  final Genre? genre;

  TvCatalogState copyWith({
    List<MediaTitle>? items,
    List<HomeSection>? sections,
    List<MediaTitle>? featured,
    List<MediaTitle>? slides,
    List<HomeHeroBanner>? heroBanners,
    List<Genre>? genres,
    bool? loading,
    bool? more,
    String? error,
    bool clearError = false,
    String? next,
    bool clearNext = false,
    Genre? genre,
    bool clearGenre = false,
  }) {
    return TvCatalogState(
      items: items ?? this.items,
      sections: sections ?? this.sections,
      featured: featured ?? this.featured,
      slides: slides ?? this.slides,
      heroBanners: heroBanners ?? this.heroBanners,
      genres: genres ?? this.genres,
      loading: loading ?? this.loading,
      more: more ?? this.more,
      error: clearError ? null : (error ?? this.error),
      next: clearNext ? null : (next ?? this.next),
      genre: clearGenre ? null : (genre ?? this.genre),
    );
  }
}
