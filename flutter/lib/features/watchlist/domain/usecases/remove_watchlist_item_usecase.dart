import 'package:injectable/injectable.dart';

import '../repository/watchlist_repository.dart';

/// حذف یک عنوان از لیست علاقه‌مندی.
@lazySingleton
class RemoveWatchlistItemUseCase {
  RemoveWatchlistItemUseCase(this._repository);

  final WatchlistRepository _repository;

  Future<void> call(String key) => _repository.remove(key);
}
