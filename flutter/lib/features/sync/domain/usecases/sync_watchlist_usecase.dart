import 'package:injectable/injectable.dart';

import '../entities/sync_result.dart';
import '../repository/sync_repository.dart';

/// همگام‌سازی لیست تماشا با حساب کاربری.
@lazySingleton
class SyncWatchlistUseCase {
  SyncWatchlistUseCase(this._repository);

  final SyncRepository _repository;

  Future<SyncResult> call({required bool upload}) =>
      _repository.syncWatchlist(upload: upload);
}
