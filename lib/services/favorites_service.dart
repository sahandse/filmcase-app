import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class FavoritesService {
  static const String _keyBookmarks = 'filmcase_bookmarks';
  static const String _keyHistory = 'filmcase_history';

  static Future<List<int>> getBookmarkedIds() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_keyBookmarks) ?? [];
    return list.map((e) => int.tryParse(e) ?? 0).where((id) => id > 0).toList();
  }

  static Future<bool> isBookmarked(int id) async {
    final ids = await getBookmarkedIds();
    return ids.contains(id);
  }

  static Future<bool> toggleBookmark(int id) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_keyBookmarks) ?? [];
    final idStr = id.toString();
    final bool willBookmark;
    if (list.contains(idStr)) {
      list.remove(idStr);
      willBookmark = false;
    } else {
      list.add(idStr);
      willBookmark = true;
    }
    await prefs.setStringList(_keyBookmarks, list);
    return willBookmark;
  }

  static Future<void> saveProgress(int titleId, int positionSec, int durationSec) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyHistory);
    final Map<String, dynamic> history = raw != null ? json.decode(raw) as Map<String, dynamic> : {};
    history[titleId.toString()] = {
      'position': positionSec,
      'duration': durationSec,
      'updated_at': DateTime.now().toIso8601String(),
    };
    await prefs.setString(_keyHistory, json.encode(history));
  }
}
