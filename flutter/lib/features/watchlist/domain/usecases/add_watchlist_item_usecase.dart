import 'package:injectable/injectable.dart';

import '../repository/watchlist_repository.dart';

/// افزودن یک عنوان به لیست علاقه‌مندی.
@lazySingleton
class AddWatchlistItemUseCase {
  AddWatchlistItemUseCase(this._repository);

  final WatchlistRepository _repository;

  Future<void> call(String key) => _repository.add(key);
}
