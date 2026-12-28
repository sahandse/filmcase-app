import 'package:filmcase/core/api/api_client.dart';
import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/detail/domain/usecases/load_detail_usecase.dart';
import 'package:filmcase/features/downloads/download_repository.dart';
import 'package:filmcase/features/watchlist/data/datasources/watchlist_remote_datasource.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'detail_state.dart';

@injectable
class DetailCubit extends Cubit<DetailState> {
  DetailCubit(
    this._loadDetail,
    this._downloads,
    this._watchlist,
    this._prefs,
    this._api,
  ) : super(DetailState(slug: null));

  final LoadDetailUseCase _loadDetail;
  final DownloadRepository _downloads;
  final WatchlistRemoteDataSource _watchlist;
  final SharedPreferences _prefs;
  final ApiClient _api;

  DownloadRepository get downloads => _downloads;
  WatchlistRemoteDataSource get watchlist => _watchlist;
  ApiClient get api => _api;
  SharedPreferences get prefs => _prefs;

  Future<void> load(String slug) async {
    emit(state.copyWith(slug: slug, loading: true, clearError: true));
    try {
      final item = await _loadDetail(slug);
      if (isClosed) return;
      MediaTitle? t;
      try {
        t = MediaTitle.fromJson(item);
      } catch (_) {}
      final saved = (_prefs.getStringList('filmcase_saved_titles') ?? const <String>[]).contains(slug);
      emit(state.copyWith(title: t, metadata: item, loading: false, saved: saved, seasonIndex: 0));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(error: e.toString(), loading: false));
    }
  }

  Future<void> toggleSaved() async {
    if (FamilyMode.enabled.value) return;
    final key = state.slug;
    if (key == null || key.isEmpty) return;
    final items = _prefs.getStringList('filmcase_saved_titles') ?? <String>[];
    final saved = !items.contains(key);
    if (saved) {
      items.add(key);
    } else {
      items.remove(key);
    }
    await _prefs.setStringList('filmcase_saved_titles', items);
    final api = _watchlist;
    // fire and forget
    // ignore: unawaited_futures
    (saved ? api.add(key) : api.remove(key)).catchError((_) {});
    if (isClosed) return;
    emit(state.copyWith(saved: saved));
  }

  void setExpandedOverview(bool v) => emit(state.copyWith(expandedOverview: v));

  void setSeasonIndex(int i) => emit(state.copyWith(seasonIndex: i));

  void setSection(int s) => emit(state.copyWith(section: s));

  void setEpisodeVariant(String v) => emit(state.copyWith(episodeVariant: v));

  void setCommentName(String v) => emit(state.copyWith(commentName: v));

  void setCommentBody(String v) => emit(state.copyWith(commentBody: v));

  void setCommentRating(int? v) => emit(state.copyWith(commentRating: v, clearCommentRating: v == null));

  void setCommentBusy(bool v) => emit(state.copyWith(commentBusy: v));

  void setResumeHandled(bool v) => emit(state.copyWith(resumeHandled: v));
}
