import 'package:filmcase/core/family/family_mode.dart';
import 'package:filmcase/features/reels/domain/usecases/load_reels_usecase.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/watchlist/domain/usecases/add_watchlist_item_usecase.dart';
import 'package:filmcase/features/watchlist/domain/usecases/remove_watchlist_item_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'reels_state.dart';

@injectable
class ReelsCubit extends Cubit<ReelsState> {
  ReelsCubit(this._loadReels, this._prefs, this._add, this._remove) : super(const ReelsState());

  final LoadReelsUseCase _loadReels;
  final SharedPreferences _prefs;
  final AddWatchlistItemUseCase _add;
  final RemoveWatchlistItemUseCase _remove;

  Future<void> load() async {
    emit(state.copyWith(loading: true, failed: false));
    try {
      final raw = await _loadReels();
      final items = raw
          .where((t) => t.slug != null && t.slug!.isNotEmpty && FamilyMode.allows(t) && (t.trailerUrl ?? '').trim().isNotEmpty)
          .toList();
      items.shuffle();
      final saved = _prefs.getStringList('filmcase_saved_titles') ?? const [];
      emit(state.copyWith(reels: items, index: 0, loading: false, failed: false, liked: saved.toSet()));
    } catch (_) {
      emit(state.copyWith(loading: false, failed: true));
    }
  }

  void setIndex(int i) {
    if (i == state.index) return;
    emit(state.copyWith(index: i));
  }

  Future<bool> toggleLike(MediaTitle title) async {
    final key = title.slug ?? '';
    if (key.isEmpty) return false;
    final saved = List<String>.from(_prefs.getStringList('filmcase_saved_titles') ?? const []);
    bool added;
    if (saved.contains(key)) {
      saved.remove(key);
      added = false;
    } else {
      saved.add(key);
      added = true;
    }
    await _prefs.setStringList('filmcase_saved_titles', saved);
    try {
      if (added) {
        await _add(key);
      } else {
        await _remove(key);
      }
    } catch (_) {}
    emit(state.copyWith(liked: saved.toSet()));
    return added;
  }
}
