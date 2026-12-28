import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/watchlist/domain/usecases/load_watchlist_usecase.dart';
import 'package:filmcase/features/watchlist/domain/usecases/remove_watchlist_item_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'watchlist_state.dart';

/// مدیریت وضعیت صفحه لیست علاقه‌مندی.
@injectable
class WatchlistCubit extends Cubit<WatchlistState> {
  WatchlistCubit(this._loadWatchlist, this._removeItem)
      : super(const WatchlistState());

  final LoadWatchlistUseCase _loadWatchlist;
  final RemoveWatchlistItemUseCase _removeItem;

  Future<void> load() async {
    final snapshot = await _loadWatchlist();
    if (isClosed) return;
    emit(state.copyWith(
      loading: false,
      signedIn: snapshot.signedIn,
      keys: snapshot.keys,
      titles: snapshot.titles,
      failed: snapshot.failed,
    ));
  }

  Future<void> remove(String key) async {
    await _removeItem(key);
    if (isClosed) return;
    final titles = Map<String, MediaTitle>.from(state.titles)..remove(key);
    final failed = Set<String>.from(state.failed)..remove(key);
    emit(state.copyWith(
      keys: state.keys.where((k) => k != key).toList(),
      titles: titles,
      failed: failed,
    ));
  }

  void selectTab(int index) {
    if (index == state.tab) return;
    emit(state.copyWith(tab: index));
  }
}
