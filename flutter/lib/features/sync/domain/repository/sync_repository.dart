import '../entities/sync_result.dart';

/// قرارداد همگام‌سازی لیست تماشا و موقعیت پخش با حساب کاربری.
abstract class SyncRepository {
  Future<int> localSavedCount();

  Future<SyncResult> syncWatchlist({required bool upload});

  Future<SyncResult> syncProgress({required bool upload});

  Future<void> saveProgress({
    required String titleKey,
    String? streamUrl,
    required int positionMs,
    required int durationMs,
  });
}
