import 'dart:async';

import 'package:filmcase/core/api/api_constants.dart';
import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/core/search/catalogue_search.dart';
import 'package:filmcase/features/search/domain/usecases/fetch_search_page_usecase.dart';
import 'package:filmcase/features/search/domain/usecases/load_search_history_usecase.dart';
import 'package:filmcase/features/search/domain/usecases/save_search_history_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'search_state.dart';

@injectable
class SearchCubit extends Cubit<SearchState> {
  SearchCubit(this._fetch, this._loadHistory, this._saveHistory)
      : super(const SearchState());

  final FetchSearchPageUseCase _fetch;
  final LoadSearchHistoryUseCase _loadHistory;
  final SaveSearchHistoryUseCase _saveHistory;

  Timer? _timer;

  void init() {
    final recent = FamilyMode.enabled.value ? const <String>[] : _loadHistory();
    emit(state.copyWith(recent: recent));
  }

  void onQueryChanged(String value) {
    _timer?.cancel();
    final gen = state.generation + 1;
    emit(state.copyWith(
      error: null,
      loading: false,
      more: false,
      searched: false,
      next: null,
      clearNext: true,
      results: const <MediaTitle>[],
      genres: const <String>{},
      generation: gen,
      query: value,
    ));
    final q = normalizeCatalogueQuery(value);
    if (q.length >= 2) {
      _timer = Timer(const Duration(milliseconds: 450), () {
        search();
      });
    }
  }

  void setType(String type) {
    emit(state.copyWith(type: type));
    search();
  }

  void setPreset(String preset) => emit(state.copyWith(preset: preset));

  void setAudio(String audio) => emit(state.copyWith(audio: audio));

  void setCountry(String country) => emit(state.copyWith(country: country));

  void setLanguage(String language) => emit(state.copyWith(language: language));

  void setYear(int year) => emit(state.copyWith(year: year));

  void setMinRating(double rating) => emit(state.copyWith(minRating: rating));

  void toggleGenre(String genre) {
    final next = Set<String>.from(state.genres);
    if (next.contains(genre)) {
      next.remove(genre);
    } else {
      next.add(genre);
    }
    emit(state.copyWith(genres: next));
  }

  void clearGenres() => emit(state.copyWith(genres: const <String>{}));

  void clearFilters() {
    emit(state.copyWith(
      preset: '',
      year: 0,
      genres: const <String>{},
      minRating: 0,
      audio: '',
      country: '',
      language: '',
    ));
  }

  Future<void> search({bool append = false, bool record = false}) async {
    _timer?.cancel();
    final q = normalizeCatalogueQuery(state.query);
    if (q.length < 2) return;
    if (append && (state.next == null || state.more || state.loading)) return;
    final generation = append ? state.generation : state.generation + 1;
    final nextUrl = state.next;
    emit(state.copyWith(
      error: null,
      loading: append ? state.loading : true,
      more: append ? true : false,
      next: append ? state.next : null,
      clearNext: !append,
      results: append ? state.results : const <MediaTitle>[],
      genres: append ? state.genres : const <String>{},
      generation: generation,
    ));
    try {
      final feed = await _fetch(nextUrl: append ? nextUrl : null, query: q, type: state.type);
      if (generation != state.generation) return;
      final merged = <String, MediaTitle>{
        if (append) for (final t in state.results) (t.slug ?? t.id?.toString() ?? t.displayTitle): t,
        for (final t in feed.items) (t.slug ?? t.id?.toString() ?? t.displayTitle): t,
      };
      String? following;
      final raw = feed.nextPageUrl;
      if (raw != null && raw.isNotEmpty) {
        final uri = Uri.parse(ApiConstants.baseApiUrl + '/titles').resolve(raw);
        if (uri.origin == Uri.parse(ApiConstants.baseApiUrl).origin) following = uri.toString();
      }
      if (following == null && feed.page != null && feed.lastPage != null && feed.page! < feed.lastPage!) {
        following = Uri.parse(ApiConstants.baseApiUrl + '/titles').replace(queryParameters: {
          'q': q,
          if (state.type.isNotEmpty) 'type': state.type,
          'page': (feed.page! + 1).toString(),
        }).toString();
      }
      final visited = Set<String>.from(state.visitedPages);
      if (nextUrl != null) visited.add(nextUrl);
      if (following == nextUrl || visited.contains(following)) following = null;
      final candidates = merged.values.toList();
      final indexed = candidates.asMap().entries.toList()
        ..sort((a, b) {
          final order = catalogueSearchRank(b.value, q).compareTo(catalogueSearchRank(a.value, q));
          return order == 0 ? a.key.compareTo(b.key) : order;
        });
      emit(state.copyWith(
        results: indexed.map((e) => e.value).toList(),
        next: following,
        clearNext: following == null,
        loading: false,
        more: false,
        searched: true,
        visitedPages: visited,
        generation: generation,
      ));
      if (record) {
        await _saveHistory([q, ...state.recent.where((s) => s != q)].take(15).toList());
        final recent = FamilyMode.enabled.value ? const <String>[] : [q, ...state.recent.where((s) => s != q)].take(15).toList();
        emit(state.copyWith(recent: recent));
      }
    } catch (_) {
      if (generation != state.generation) return;
      emit(state.copyWith(
        error: 'دریافت نتایج ناموفق بود. دوباره تلاش کنید.',
        loading: false,
        more: false,
      ));
    }
  }

  Future<void> chooseRecent(String value) async {
    emit(state.copyWith(query: value));
    await search(record: true);
  }

  Future<void> saveHistoryEmpty() async {
    await _saveHistory(const <String>[]);
    emit(state.copyWith(recent: const <String>[]));
  }

  Future<void> removeRecent(String value) async {
    final next = state.recent.where((s) => s != value).toList();
    await _saveHistory(next);
    emit(state.copyWith(recent: next));
  }

}

