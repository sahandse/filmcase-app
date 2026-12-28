import 'package:filmcase/features/history/watch_history.dart';
import 'package:filmcase/features/watchlist/data/datasources/watchlist_local_datasource.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// داده‌های محلی کتابخانه شخصی: تاریخچه تماشا و تعداد علاقه‌مندی‌ها.
@lazySingleton
class LibraryLocalDataSource {
  LibraryLocalDataSource(this._prefs);

  final SharedPreferences _prefs;

  List<Map<String, dynamic>> readHistory() => WatchHistory.read(_prefs);

  int savedCount() =>
      _prefs.getStringList(WatchlistLocalDataSource.storageKey)?.length ?? 0;

  ValueListenable<int> get revision => WatchHistory.revision;
}
