import 'dart:convert';

import '../../core/api/api_client.dart';
import '../../core/di/injection_container.dart';
import '../auth/auth_repository.dart';

/// Server side of the watchlist.
///
/// Guests keep the list only on the device. A signed-in user gets the same
/// list on every device: add, remove and a one-shot merge.
class WatchlistApi {
  WatchlistApi({ApiClient? api, AuthRepository? auth})
      : _api = api ?? sl<ApiClient>(),
        _auth = auth ?? sl<AuthRepository>();

  final ApiClient _api;
  final AuthRepository _auth;

  Future<bool> _ready() => _auth.isLoggedIn();

  Future<void> add(String key) async {
    if (key.isEmpty || !await _ready()) return;
    await _api.postRaw('/watchlist', body: {'title_key': key});
  }

  Future<void> remove(String key) async {
    if (key.isEmpty || !await _ready()) return;
    await _api.deleteRaw('/watchlist/${Uri.encodeComponent(key)}');
  }

  /// Puts the server list and [local] together.
  ///
  /// Returns null when the user is not signed in or the server does not
  /// answer, so the caller can keep the device list.
  Future<List<String>?> merge(List<String> local) async {
    if (!await _ready()) return null;
    final resp = await _api.getRaw('/watchlist');
    if (!resp.isSuccessful || resp.rawBody.isEmpty) return null;
    List<String> server;
    try {
      final decoded = jsonDecode(resp.rawBody);
      final raw = decoded is Map ? decoded['data'] : decoded;
      server = raw is List
          ? raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
          : <String>[];
    } catch (_) {
      return null;
    }
    final merged = <String>{...local, ...server}.toList();
    final serverSet = server.toSet();
    if (merged.length != serverSet.length || !merged.every(serverSet.contains)) {
      await _api.postRaw('/watchlist/sync', body: {'title_keys': merged});
    }
    return merged;
  }
}
