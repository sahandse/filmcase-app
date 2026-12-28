import 'package:injectable/injectable.dart';

import '../entities/sync_result.dart';
import '../repository/sync_repository.dart';

/// همگام‌سازی موقعیت پخش با حساب کاربری.
@lazySingleton
class SyncProgressUseCase {
  SyncProgressUseCase(this._repository);

  final SyncRepository _repository;

  Future<SyncResult> call({required bool upload}) =>
      _repository.syncProgress(upload: upload);
}
