import 'dart:async';

import 'package:filmcase/core/api/api_constants.dart';
import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/browse/domain/usecases/fetch_browse_page_usecase.dart';
import 'package:filmcase/features/browse/domain/usecases/load_browse_genres_usecase.dart';
import 'package:filmcase/features/watchlist/domain/usecases/add_watchlist_item_usecase.dart';
import 'package:filmcase/features/watchlist/domain/usecases/remove_watchlist_item_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'browse_state.dart';

@injectable
class BrowseCubit extends Cubit<BrowseState> {
  BrowseCubit(
    this._fetch,
    this._loadGenres,
    this._prefs,
    this._add,
    this._remove,
  ) : super(const BrowseState());

  final FetchBrowsePageUseCase _fetch;
  final LoadBrowseGenresUseCase _loadGenres;
  final SharedPreferences _prefs;
  final AddWatchlistItemUseCase _add;
  final RemoveWatchlistItemUseCase _remove;

  // type is passed via init since cubit is created without params
  String _type = '';

  void init(String type) {
    _type = type;
    _readSaved();
    _loadGenresInternal();
    load();
  }

  Future<void> _readSaved() async {
    final saved = (_prefs.getStringList('filmcase_saved_titles') ?? const <String>[]).toSet();
    emit(state.copyWith(saved: saved));
  }

  Future<void> _loadGenresInternal() async {
    final genres = await _loadGenres();
    emit(state.copyWith(genres: genres));
  }

  Future<void> load({bool append = false}) async {
    if (append && (state.loading || state.more || state.next == null)) return;
    final generation = append ? state.generation : state.generation + 1;
    final nextUrl = state.next;
    emit(state.copyWith(
      loading: append ? state.loading : true,
      more: append ? true : false,
      error: null,
      moreError: null,
      next: append ? state.next : null,
      clearNext: !append,
      generation: generation,
    ));
    try {
      final page = await _fetch(
        nextUrl: append ? nextUrl : null,
        type: _type,
        genreSlug: state.genre?.slug ?? state.genre?.id.toString(),
        audio: state.audio,
        sort: state.sort,
        query: state.query,
      );
      if (generation != state.generation) return;
      final merged = <String, MediaTitle>{
        if (append) for (final item in state.items) (item.slug ?? item.id?.toString() ?? item.displayTitle): item,
        for (final item in page.items) (item.slug ?? item.id?.toString() ?? item.displayTitle): item,
      };
      String? following = page.nextPageUrl;
      if (following != null && following.isNotEmpty) {
        final resolved = Uri.parse(ApiConstants.baseApiUrl + '/titles').resolve(following);
        if (resolved.origin != Uri.parse(ApiConstants.baseApiUrl).origin) {
          following = null;
        } else {
          following = resolved.toString();
        }
      }
      if (following == nextUrl || (append && merged.length == state.items.length)) following = null;
      emit(state.copyWith(
        items: merged.values.toList(),
        next: following,
        clearNext: following == null,
        loading: false,
        more: false,
      ));
    } catch (_) {
      if (generation != state.generation) return;
      emit(state.copyWith(
        loading: false,
        more: false,
        error: append ? state.error : 'دریافت اطلاعات ناموفق بود',
        moreError: append ? 'دریافت صفحه بعد ناموفق بود' : state.moreError,
      ));
    }
  }

  void reset() {
    emit(state.copyWith(
      genre: null,
      clearGenre: true,
      audio: '',
      sort: '',
      country: '',
      language: '',
      minRating: 0,
      minYear: 0,
      query: '',
      showSearch: false,
    ));
    load();
  }

  Future<void> bookmark(MediaTitle title) async {
    if (FamilyMode.enabled.value) return;
    final key = title.slug ?? title.id?.toString();
    if (key == null || key.isEmpty) return;
    final items = Set<String>.from(state.saved);
    final added = !items.remove(key);
    if (added) items.add(key);
    emit(state.copyWith(saved: items));
    try {
      if (added) {
        await _add(key);
      } else {
        await _remove(key);
      }
    } catch (_) {}
  }

  // setters
  void setShowSearch(bool v) => emit(state.copyWith(showSearch: v));

  void setExpandedFilters(bool v) => emit(state.copyWith(expandedFilters: v));

  void setMode(int m) => emit(state.copyWith(mode: m));

  void setSort(String s) {
    emit(state.copyWith(sort: s));
    load();
  }

  void setGenre(Genre? g) {
    emit(state.copyWith(genre: g, clearGenre: g == null));
    load();
  }

  void setAudio(String a) {
    emit(state.copyWith(audio: a));
    load();
  }

  void setCountry(String c) => emit(state.copyWith(country: c));

  void setLanguage(String l) => emit(state.copyWith(language: l));

  void setMinYear(int y) => emit(state.copyWith(minYear: y));

  void setMinRating(double r) => emit(state.copyWith(minRating: r));

  void setQuery(String q) => emit(state.copyWith(query: q));

  void applyFilters() {
    // minRating already set via setMinRating; just rebuild (visible filters in view)
    emit(state.copyWith());
  }
}
