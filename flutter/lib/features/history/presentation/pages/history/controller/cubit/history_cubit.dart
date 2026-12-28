import 'dart:async';

import 'package:filmcase/features/history/domain/usecases/clear_watch_history_usecase.dart';
import 'package:filmcase/features/history/domain/usecases/load_watch_history_usecase.dart';
import 'package:filmcase/features/history/domain/usecases/remove_watch_history_entry_usecase.dart';
import 'package:filmcase/features/history/domain/usecases/watch_history_changes_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'history_state.dart';

/// مدیریت وضعیت صفحه تاریخچه تماشا.
@injectable
class HistoryCubit extends Cubit<HistoryState> {
  HistoryCubit(
    this._load,
    this._remove,
    this._clear,
    WatchHistoryChangesUseCase changes,
  ) : super(const HistoryState()) {
    _subscription = changes().listen((_) => load());
  }

  final LoadWatchHistoryUseCase _load;
  final RemoveWatchHistoryEntryUseCase _remove;
  final ClearWatchHistoryUseCase _clear;
  StreamSubscription<void>? _subscription;

  Future<void> load() async {
    final entries = await _load();
    if (isClosed) return;
    emit(state.copyWith(entries: entries, loading: false));
  }

  void selectFilter(bool unfinished) {
    if (unfinished == state.unfinished) return;
    emit(state.copyWith(unfinished: unfinished));
  }

  Future<void> remove(String key) async {
    await _remove(key);
  }

  Future<void> clear() async {
    await _clear();
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
