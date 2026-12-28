import 'package:injectable/injectable.dart';

import '../repository/sync_repository.dart';

/// تعداد عنوان‌های ذخیره‌شده روی دستگاه.
@lazySingleton
class LoadLocalSavedCountUseCase {
  LoadLocalSavedCountUseCase(this._repository);

  final SyncRepository _repository;

  Future<int> call() => _repository.localSavedCount();
}
