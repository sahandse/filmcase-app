import 'dart:convert';

import 'package:injectable/injectable.dart';

import '../../../../core/api/api_client.dart';
import '../../../auth/domain/repository/auth_repository.dart';

/// ارتباط با API لیست علاقه‌مندی حساب کاربری.
@lazySingleton
class WatchlistRemoteDataSource {
  WatchlistRemoteDataSource({
    required ApiClient api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final ApiClient _api;
  final AuthRepository _auth;

  Future<bool> isSignedIn() => _auth.isLoggedIn();

  Future<void> add(String key) async {
    if (key.isEmpty || !await isSignedIn()) return;
    await _api.postRaw('/watchlist', body: {'title_key': key});
  }

  Future<void> remove(String key) async {
    if (key.isEmpty || !await isSignedIn()) return;
    await _api.deleteRaw('/watchlist/${Uri.encodeComponent(key)}');
  }

  /// لیست دستگاه و سرور را ادغام می‌کند؛ اگر کاربر وارد نشده باشد null است.
  Future<List<String>?> merge(List<String> local) async {
    if (!await isSignedIn()) return null;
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

  /// جزئیات خام یک عنوان را از سرور می‌خواند.
  Future<Map<String, dynamic>?> fetchTitleDto(String key) async {
    try {
      final result = await _api.getRaw('/titles/${Uri.encodeComponent(key)}');
      if (!result.isSuccessful) return null;
      final decoded = jsonDecode(result.rawBody);
      if (decoded is Map) {
        final data = decoded['data'] is Map ? decoded['data'] as Map : decoded;
        final item = data['title'] is Map ? data['title'] as Map : data;
        return Map<String, dynamic>.from(item);
      }
    } catch (_) {}
    return null;
  }
}
