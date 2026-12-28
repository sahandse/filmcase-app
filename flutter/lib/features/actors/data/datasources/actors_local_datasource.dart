import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ذخیره بازیگران فالوشده روی دستگاه.
@lazySingleton
class ActorsLocalDataSource {
  ActorsLocalDataSource(this._prefs);

  final SharedPreferences _prefs;

  static const String storageKey = 'filmcase_followed_actors';

  Set<String> readFollowed() =>
      (_prefs.getStringList(storageKey) ?? const []).toSet();

  Future<Set<String>> toggleFollow(String name) async {
    final list = List<String>.from(_prefs.getStringList(storageKey) ?? const []);
    if (list.contains(name)) {
      list.remove(name);
    } else {
      list.add(name);
    }
    await _prefs.setStringList(storageKey, list);
    return list.toSet();
  }
}
