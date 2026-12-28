import 'dart:convert';

import 'package:filmcase/features/history/data/datasources/history_local_datasource.dart';
import 'package:filmcase/features/watchlist/data/datasources/watchlist_local_datasource.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/sync_result.dart';
import '../../domain/repository/sync_repository.dart';
import '../datasources/sync_remote_datasource.dart';

/// پیاده‌سازی همگام‌سازی بین حافظه دستگاه و حساب کاربری.
@LazySingleton(as: SyncRepository)
class SyncRepositoryImpl implements SyncRepository {
  SyncRepositoryImpl(
    this._remote,
    this._watchlist,
    this._history,
    this._prefs,
  );

  final SyncRemoteDataSource _remote;
  final WatchlistLocalDataSource _watchlist;
  final HistoryLocalDataSource _history;
  final SharedPreferences _prefs;

  static const String _networkError =
      'ارتباط با API همگام‌سازی ناموفق بود. وضعیت حساب و سرور را بررسی کنید.';
  /// Last send per title, to keep the traffic small.
  static final Map<String, int> _lastSent = {};

  @override
  Future<void> saveProgress({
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
      if (!await _remote.isSignedIn()) return;
      await _remote.saveProgress(
        titleKey: titleKey,
        streamUrl: streamUrl,
        positionMs: positionMs,
        durationMs: durationMs,
      );
    } catch (_) {
      // A lost position is not worth an error message during playback.
    }
  }

  @override
  Future<int> localSavedCount() async => _watchlist.readKeys().length;

  @override
  Future<SyncResult> syncWatchlist({required bool upload}) async {
    await _remote.ensureSignedIn();
    final response = await _remote.getWatchlist();
    if (!response.isSuccessful) throw Exception(_networkError);
    final raw = jsonDecode(response.rawBody);
    if (raw is! Map || raw['data'] is! List) {
      throw Exception('ساختار پاسخ سرور معتبر نیست.');
    }
    final remote = <String>{};
    for (final item in raw['data'] as List) {
      final key = item is String
          ? item
          : item is Map
              ? (item['title_key'] ?? item['detail_key'] ?? item['slug'])
                  ?.toString()
              : null;
      if (key == null || key.trim().isEmpty) {
        throw Exception('شناسه عنوان در پاسخ سرور موجود نیست.');
      }
      remote.add(key);
    }
    final local = _watchlist.readKeys().toSet();
    final merged = {...local, ...remote};
    if (upload) {
      final syncResponse = await _remote.syncWatchlist(merged.toList());
      if (!syncResponse.isSuccessful) throw Exception(_networkError);
    }
    final latest = _watchlist.readKeys();
    await _watchlist.writeKeys({...latest, ...merged}.toList());
    return SyncResult(
      remoteCount: upload ? merged.length : remote.length,
      message: upload
          ? 'لیست تماشا با سرور همگام شد.'
          : 'لیست تماشای سرور به دستگاه اضافه شد.',
    );
  }

  @override
  Future<SyncResult> syncProgress({required bool upload}) async {
    await _remote.ensureSignedIn();
    final response = await _remote.getProgress();
    if (!response.isSuccessful) throw Exception('sync');
    final raw = jsonDecode(response.rawBody);
    if (raw is! Map || raw['data'] is! List) {
      throw Exception('ساختار پاسخ موقعیت پخش معتبر نیست.');
    }
    final remote = <Map<String, dynamic>>[];
    for (final item in raw['data'] as List) {
      if (item is! Map) throw Exception('اطلاعات موقعیت پخش معتبر نیست.');
      final key = item['title_key']?.toString() ?? '';
      final url = item['stream_url']?.toString() ?? '';
      final pos = int.tryParse(item['position_ms'].toString());
      final dur = int.tryParse(item['duration_ms'].toString());
      if (key.isEmpty || pos == null || dur == null || dur <= 0 || pos < 0 || pos > dur) {
        continue;
      }
      remote.add({
        'title_key': key,
        'stream_url': url,
        'position_ms': pos,
        'duration_ms': dur,
      });
    }
    final local = _history.readEntries();
    final items = <Map<String, dynamic>>[];
    for (final entry in local) {
      final key = entry['key']?.toString() ?? '';
      final url = entry['stream_url']?.toString() ?? '';
      final uri = Uri.tryParse(url);
      final pos = int.tryParse(entry['position'].toString());
      final dur = int.tryParse(entry['duration'].toString());
      // Do not upload signed URLs, credentials or local file paths.
      if (key.isEmpty ||
          uri == null ||
          uri.scheme != 'https' ||
          uri.userInfo.isNotEmpty ||
          uri.hasQuery ||
          uri.hasFragment ||
          pos == null ||
          dur == null ||
          dur <= 0 ||
          pos < 0 ||
          pos > dur) {
        continue;
      }
      items.add({
        'title_key': key,
        'stream_url': url,
        'position_ms': pos,
        'duration_ms': dur,
      });
    }
    if (upload && items.isNotEmpty) {
      // Preserve remote-only entries and do not overwrite conflicts without a server timestamp contract.
      final remoteKeys = remote.map((e) => e['title_key']).toSet();
      final fresh = items.where((e) => !remoteKeys.contains(e['title_key'])).toList();
      if (fresh.isNotEmpty) {
        final syncResponse = await _remote.syncProgress([...remote, ...fresh]);
        if (!syncResponse.isSuccessful) throw Exception('sync');
      }
    }
    var imported = 0;
    for (final item in remote) {
      final key = item['title_key'] as String;
      final prefKey = 'filmcase_position_${base64Url.encode(utf8.encode(key))}';
      if (_prefs.containsKey(prefKey)) continue;
      final pos = item['position_ms'] as int;
      final dur = item['duration_ms'] as int;
      await _prefs.setInt(prefKey, pos >= dur - 5000 ? 0 : pos);
      imported++;
    }
    return SyncResult(
      remoteCount: remote.length,
      message: 'موقعیت‌های جدید دریافت‌شده: $imported. موقعیت‌های قبلی بدون تغییر باقی ماندند.',
    );
  }
}
