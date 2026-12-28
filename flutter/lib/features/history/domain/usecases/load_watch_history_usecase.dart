import 'package:injectable/injectable.dart';

import '../entities/watch_history_entry.dart';
import '../repository/history_repository.dart';

/// خواندن همه ردیف‌های تاریخچه تماشا.
@lazySingleton
class LoadWatchHistoryUseCase {
  LoadWatchHistoryUseCase(this._repository);

  final HistoryRepository _repository;

  Future<List<WatchHistoryEntry>> call() => _repository.entries();
}
