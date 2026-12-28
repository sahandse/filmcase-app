import '../../core/api/api_client.dart';
import '../../core/di/injection_container.dart';
import '../auth/auth_repository.dart';

/// Sends the playback position to the account.
///
/// The history screen already keeps a copy on the device. This copy lets
/// another phone or the TV continue from the same place.
class ProgressApi {
  ProgressApi({ApiClient? api, AuthRepository? auth})
      : _api = api ?? sl<ApiClient>(),
        _auth = auth ?? sl<AuthRepository>();

  final ApiClient _api;
  final AuthRepository _auth;

  /// Last send per title, to keep the traffic small.
  static final Map<String, int> _lastSent = {};

  Future<void> save({
    required String titleKey,
    String? streamUrl,
    required int positionMs,
    required int durationMs,
  }) async {
    if (titleKey.isEmpty || positionMs < 5000) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final last = _lastSent[titleKey] ?? 0;
    if (now - last < 15000) return;
    _lastSent[titleKey] = now;
    try {
      if (!await _auth.isLoggedIn()) return;
      await _api.postRaw('/progress', body: {
        'title_key': titleKey,
        'stream_url': streamUrl,
        'position_ms': positionMs,
        'duration_ms': durationMs,
      });
    } catch (_) {
      // A lost position is not worth an error message during playback.
    }
  }
}
