import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/home/domain/usecases/load_home_feed_usecase.dart';
import 'package:filmcase/features/home/domain/usecases/load_site_genres_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'home_state.dart';

@injectable
class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._loadFeed, this._loadGenres) : super(const HomeState());

  final LoadHomeFeedUseCase _loadFeed;
  final LoadSiteGenresUseCase _loadGenres;

  int _genreGeneration = 0;

  void init() {
    load();
  }

  Future<void> load() async {
    emit(state.copyWith(loading: true, clearError: true));
    loadSiteGenres();
    try {
      final feed = await _loadFeed();
      if (isClosed) return;
      emit(state.copyWith(feed: feed, loading: false));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(error: e.toString(), loading: false));
    }
  }

  Future<void> loadSiteGenres() async {
    final gen = ++_genreGeneration;
    try {
      final genres = await _loadGenres();
      if (isClosed || gen != _genreGeneration) return;
      emit(state.copyWith(siteGenres: genres, genreError: false, genreGeneration: gen));
    } catch (_) {
      if (isClosed || gen != _genreGeneration) return;
      emit(state.copyWith(genreError: true));
    }
  }

  void setVariant(String v) => emit(state.copyWith(variant: v));

  void setYear(int y) => emit(state.copyWith(year: y));

  void clearFilters() => emit(state.copyWith(variant: '', year: 0));
}
