import 'package:filmcase/features/sync/domain/usecases/load_local_saved_count_usecase.dart';
import 'package:filmcase/features/sync/domain/usecases/sync_progress_usecase.dart';
import 'package:filmcase/features/sync/domain/usecases/sync_watchlist_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'sync_state.dart';

/// مدیریت وضعیت صفحه همگام‌سازی.
@injectable
class SyncCubit extends Cubit<SyncState> {
  SyncCubit(this._localCount, this._syncWatchlist, this._syncProgress)
      : super(const SyncState());

  final LoadLocalSavedCountUseCase _localCount;
  final SyncWatchlistUseCase _syncWatchlist;
  final SyncProgressUseCase _syncProgress;

  Future<void> loadLocalCount() async {
    final count = await _localCount();
    if (isClosed) return;
    emit(state.copyWith(localCount: count));
  }

  Future<void> syncWatchlist({required bool upload}) async {
    if (state.busy) return;
    emit(state.copyWith(busy: true, clearMessage: true));
    try {
      final result = await _syncWatchlist(upload: upload);
      if (isClosed) return;
      emit(state.copyWith(
        remoteCount: result.remoteCount,
        message: result.message,
        localCount: upload ? result.remoteCount : state.localCount,
      ));
      await loadLocalCount();
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(message: e.toString().replaceFirst('Exception: ', '')));
    } finally {
      if (!isClosed) emit(state.copyWith(busy: false));
    }
  }

  Future<void> syncProgress({required bool upload}) async {
    if (state.busy) return;
    emit(state.copyWith(busy: true, clearMessage: true));
    try {
      final result = await _syncProgress(upload: upload);
      if (isClosed) return;
      emit(state.copyWith(
        progressCount: result.remoteCount,
        message: result.message,
      ));
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(
        message: 'همگام‌سازی موقعیت پخش ناموفق بود. اتصال و API سرور را بررسی کنید.',
      ));
    } finally {
      if (!isClosed) emit(state.copyWith(busy: false));
    }
  }
}
