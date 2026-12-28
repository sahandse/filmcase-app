import 'package:injectable/injectable.dart';

import '../repository/sync_repository.dart';

/// ذخیره موقعیت پخش فعلی در حساب کاربری (با محدودیت تعداد ارسال).
@lazySingleton
class SaveProgressUseCase {
  SaveProgressUseCase(this._repository);

  final SyncRepository _repository;

  Future<void> call({
    required String titleKey,
    String? streamUrl,
    required int positionMs,
    required int durationMs,
  }) =>
      _repository.saveProgress(
        titleKey: titleKey,
        streamUrl: streamUrl,
        positionMs: positionMs,
        durationMs: durationMs,
      );
}
