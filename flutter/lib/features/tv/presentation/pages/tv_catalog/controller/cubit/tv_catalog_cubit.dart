import 'package:filmcase/core/api/api_constants.dart';
import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/core/tv/tv_channels_bridge.dart';
import 'package:filmcase/features/tv/domain/usecases/fetch_tv_home_usecase.dart';
import 'package:filmcase/features/tv/domain/usecases/fetch_tv_titles_usecase.dart';
import 'package:filmcase/features/tv/domain/usecases/load_tv_genres_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'tv_catalog_state.dart';

@injectable
class TvCatalogCubit extends Cubit<TvCatalogState> {
  TvCatalogCubit(
    this._fetchHome,
    this._fetchTitles,
    this._loadGenres,
    this._prefs,
  ) : super(const TvCatalogState());

  final FetchTvHomeUseCase _fetchHome;
  final FetchTvTitlesUseCase _fetchTitles;
  final LoadTvGenresUseCase _loadGenres;
  final SharedPreferences _prefs;

  SharedPreferences get prefs => _prefs;

  // Expose for view sync (SharedPreferences not needed here; ApiClient via datasource).

  String _type = '';
  bool _search = false;
  String _query = '';
  String _sort = 'updated';
  String _variant = '';

  bool get isHome => _type.isEmpty && !_search;

  void init({required String type, required bool search, required String initialQuery}) {
    _type = type;
    _search = search;
    _query = initialQuery;
  }

  void setQuery(String v) => _query = v;
  String get query => _query;
  void setSort(String v) => _sort = v;
  String get sort => _sort;
  void setVariant(String v) => _variant = v;
  String get variant => _variant;
  void setGenre(Genre? g) => emit(state.copyWith(genre: g, clearGenre: g == null));

  Future<void> loadGenres() async {
    final genres = await _loadGenres();
    emit(state.copyWith(genres: genres));
  }

  Future<void> load({bool append = false}) async {
    if (append && (state.loading || state.more || state.next == null)) return;
    final gen = state.hashCode; // placeholder generation
    emit(state.copyWith(loading: !append, more: append, error: null, clearError: true, next: append ? state.next : null, clearNext: !append));
    try {
      if (isHome) {
        final decoded = await _fetchHome();
        final feed = HomeFeed.fromJson(decoded);
        final featured = feed.banners.where(FamilyMode.allows).where((t) => t.slug != null && t.posterUrl?.isNotEmpty == true).toList();
        final sections = feed.sections.map((s) => HomeSection(title: s.title, items: s.items.where(FamilyMode.allows).toList())).where((s) => s.items.isNotEmpty).toList();
        final items = <MediaTitle>[...featured, ...sections.expand((s) => s.items)];
        final seenSlides = <String>{};
        final slides = <MediaTitle>[for (final t in items) if (t.slug != null && FamilyMode.allows(t) && t.backdropUrl?.isNotEmpty == true && seenSlides.add(t.slug!)) t].take(5).toList();
        final heroBanners = FamilyMode.enabled.value ? const <HomeHeroBanner>[] : feed.heroBanners;
        TvChannelsBridge.sync(featured: featured, sections: sections);
        emit(state.copyWith(items: items, sections: sections, featured: featured, slides: slides.isEmpty ? featured.where((t) => t.slug != null).toList() : slides, heroBanners: heroBanners, loading: false, more: false));
      } else {
        final page = await _fetchTitles(nextUrl: append ? state.next : null, type: _type, query: _query, sort: _sort, genreSlug: state.genre?.slug ?? state.genre?.id.toString(), variant: _variant);
        final unique = <String, MediaTitle>{if (append) for (final t in state.items) (t.slug ?? t.displayTitle): t, for (final t in page.items.where(FamilyMode.allows)) (t.slug ?? t.displayTitle): t};
        final items = unique.values.toList();
        String? raw = page.nextPageUrl;
        String? candidate;
        if (raw != null) {
          final uri = Uri.parse(ApiConstants.baseApiUrl + '/titles').resolve(raw);
          if (uri.origin == Uri.parse(ApiConstants.baseApiUrl).origin) candidate = uri.toString();
        }
        if (candidate == state.next && append) candidate = null;
        emit(state.copyWith(items: items, next: candidate, clearNext: candidate == null, loading: false, more: false));
      }
    } catch (_) {
      emit(state.copyWith(loading: false, more: false, error: 'دریافت اطلاعات ناموفق بود'));
    }
  }
}
