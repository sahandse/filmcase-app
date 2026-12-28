import 'package:injectable/injectable.dart';

import '../../../../core/models/filmcase_models.dart';
import '../../domain/entities/watchlist_snapshot.dart';
import '../../domain/repository/watchlist_repository.dart';
import '../datasources/watchlist_local_datasource.dart';
import '../datasources/watchlist_remote_datasource.dart';

/// پیاده‌سازی لیست علاقه‌مندی با ادغام لیست دستگاه و حساب کاربری.
@LazySingleton(as: WatchlistRepository)
class WatchlistRepositoryImpl implements WatchlistRepository {
  WatchlistRepositoryImpl(this._local, this._remote);

  final WatchlistLocalDataSource _local;
  final WatchlistRemoteDataSource _remote;

  @override
  Future<WatchlistSnapshot> load() async {
    final signedIn = await _remote.isSignedIn();
    var keys = _local.readKeys();
    if (signedIn) {
      try {
        final merged = await _remote.merge(keys);
        if (merged != null) {
          final current = keys.toSet();
          final next = merged.toSet();
          if (current.length != next.length || !current.containsAll(next)) {
            await _local.writeKeys(merged);
            keys = merged;
          }
        }
      } catch (_) {}
    }
    final titles = <String, MediaTitle>{};
    final failed = <String>{};
    final unique = keys.toSet().toList();
    final results = await Future.wait(
      unique.map((key) async => MapEntry(key, await _remote.fetchTitleDto(key))),
    );
    for (final result in results) {
      final dto = result.value;
      if (dto != null) {
        titles[result.key] = MediaTitle.fromJson(dto);
      } else {
        failed.add(result.key);
      }
    }
    return WatchlistSnapshot(
      signedIn: signedIn,
      keys: keys,
      titles: titles,
      failed: failed,
    );
  }

  @override
  Future<void> add(String key) async {
    final keys = _local.readKeys();
    if (!keys.contains(key)) {
      keys.add(key);
      await _local.writeKeys(keys);
    }
    try {
      await _remote.add(key);
    } catch (_) {}
  }

  @override
  Future<void> remove(String key) async {
    final keys = _local.readKeys()..remove(key);
    await _local.writeKeys(keys);
    try {
      await _remote.remove(key);
    } catch (_) {}
  }
}
