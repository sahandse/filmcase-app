import 'package:injectable/injectable.dart';

import '../repository/history_repository.dart';

/// حذف یک ردیف از تاریخچه تماشا.
@lazySingleton
class RemoveWatchHistoryEntryUseCase {
  RemoveWatchHistoryEntryUseCase(this._repository);

  final HistoryRepository _repository;

  Future<void> call(String key) => _repository.remove(key);
}
