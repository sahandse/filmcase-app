import 'package:filmcase/features/history/watch_history.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// دسترسی محلی به تاریخچه تماشا روی دستگاه.
@lazySingleton
class HistoryLocalDataSource {
  HistoryLocalDataSource(this._prefs);

  final SharedPreferences _prefs;

  List<Map<String, dynamic>> readEntries() => WatchHistory.read(_prefs);

  Future<void> remove(String key) => WatchHistory.remove(_prefs, key);

  Future<void> clear() => WatchHistory.clear(_prefs);

  ValueListenable<int> get revision => WatchHistory.revision;
}
