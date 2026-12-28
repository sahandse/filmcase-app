import '../entities/watchlist_snapshot.dart';

/// قرارداد عملیات لیست علاقه‌مندی (دستگاه و حساب کاربری).
abstract class WatchlistRepository {
  Future<WatchlistSnapshot> load();

  Future<void> add(String key);

  Future<void> remove(String key);
}
