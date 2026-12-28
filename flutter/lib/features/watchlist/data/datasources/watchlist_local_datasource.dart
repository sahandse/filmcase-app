import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ذخیره و خواندن کلیدهای لیست علاقه‌مندی روی دستگاه.
@lazySingleton
class WatchlistLocalDataSource {
  WatchlistLocalDataSource(this._prefs);

  final SharedPreferences _prefs;

  static const String storageKey = 'filmcase_saved_titles';

  List<String> readKeys() =>
      List<String>.from(_prefs.getStringList(storageKey) ?? const []);

  Future<void> writeKeys(List<String> keys) async {
    await _prefs.setStringList(storageKey, keys);
  }
}
