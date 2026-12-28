import 'package:injectable/injectable.dart';

import '../entities/watchlist_snapshot.dart';
import '../repository/watchlist_repository.dart';

/// بارگذاری لیست علاقه‌مندی دستگاه و همگام‌سازی با حساب کاربری.
@lazySingleton
class LoadWatchlistUseCase {
  LoadWatchlistUseCase(this._repository);

  final WatchlistRepository _repository;

  Future<WatchlistSnapshot> call() => _repository.load();
}
