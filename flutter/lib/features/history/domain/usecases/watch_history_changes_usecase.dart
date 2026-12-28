import 'package:injectable/injectable.dart';

import '../repository/history_repository.dart';

/// جریان تغییرات تاریخچه تماشا.
@lazySingleton
class WatchHistoryChangesUseCase {
  WatchHistoryChangesUseCase(this._repository);

  final HistoryRepository _repository;

  Stream<void> call() => _repository.changes;
}
