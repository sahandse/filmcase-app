import '../entities/watch_history_entry.dart';

/// قرارداد تاریخچه تماشای دستگاه.
abstract class HistoryRepository {
  Stream<void> get changes;

  Future<List<WatchHistoryEntry>> entries();

  Future<void> remove(String key);

  Future<void> clear();
}
