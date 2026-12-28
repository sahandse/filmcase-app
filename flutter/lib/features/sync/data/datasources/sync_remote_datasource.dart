import 'package:filmcase/core/api/api_client.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/auth/domain/repository/auth_repository.dart';
import 'package:injectable/injectable.dart';

/// ارتباط با API همگام‌سازی لیست تماشا و موقعیت پخش.
@lazySingleton
class SyncRemoteDataSource {
  SyncRemoteDataSource({required ApiClient api, required AuthRepository auth})
      : _api = api,
        _auth = auth;

  final ApiClient _api;
  final AuthRepository _auth;

  Future<void> ensureSignedIn() async {
    final token = await _auth.token();
    if (token == null || token.isEmpty) {
      throw Exception('ابتدا وارد حساب کاربری شوید.');
    }
  }

  Future<bool> isSignedIn() => _auth.isLoggedIn();

  Future<RawApiResponse> saveProgress({
    required String titleKey,
    String? streamUrl,
    required int positionMs,
    required int durationMs,
  }) =>
      _api.postRaw('/progress', body: {
        'title_key': titleKey,
        'stream_url': streamUrl,
        'position_ms': positionMs,
        'duration_ms': durationMs,
      });

  Future<RawApiResponse> getWatchlist() => _api.getRaw('/watchlist');

  Future<RawApiResponse> syncWatchlist(List<String> keys) =>
      _api.postRaw('/watchlist/sync', body: {'title_keys': keys});

  Future<RawApiResponse> getProgress() => _api.getRaw('/progress');

  Future<RawApiResponse> syncProgress(List<Map<String, dynamic>> items) =>
      _api.postRaw('/progress/sync', body: {'items': items});
}
