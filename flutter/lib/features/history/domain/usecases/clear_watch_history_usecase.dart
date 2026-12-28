import 'package:injectable/injectable.dart';

import '../repository/history_repository.dart';

/// پاک کردن کامل تاریخچه تماشا.
@lazySingleton
class ClearWatchHistoryUseCase {
  ClearWatchHistoryUseCase(this._repository);

  final HistoryRepository _repository;

  Future<void> call() => _repository.clear();
}
