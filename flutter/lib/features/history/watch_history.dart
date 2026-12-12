import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WatchHistory {
  static const key = 'filmcase_watch_history_v1';
  static final revision = ValueNotifier<int>(0);

  static String? _indexedRaw;
  static Map<String,double> _bySlug=const {};
  static double progressForSlug(SharedPreferences prefs,String slug){
    final raw=prefs.getString(key)??'[]';
    if(raw!=_indexedRaw){
      final next=<String,double>{};
      for(final entry in read(prefs)){
        final id=entry['slug'];
        if(id is String&&id.isNotEmpty&&entry['completed']!=true){next.putIfAbsent(id,()=>progress(entry));}
      }
      _bySlug=next;_indexedRaw=raw;
    }
    return _bySlug[slug]??0;
  }

  static List<Map<String, dynamic>> read(SharedPreferences prefs) {
    try {
      final raw = jsonDecode(prefs.getString(key) ?? '[]');
      return (raw as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) { return []; }
  }

  static List<Map<String, dynamic>> continueWatching(SharedPreferences prefs) =>
      read(prefs).where((entry) => entry['completed'] != true &&
          entry['continue_hidden'] != true &&
          entry['slug'] is String && (entry['slug'] as String).isNotEmpty &&
          entry['key'] is String && (entry['key'] as String).isNotEmpty).take(10).toList();

  static int? remainingMinutes(Map<String,dynamic> item) {
    final duration = item['duration'];
    final position = item['position'];
    if (duration is! num || position is! num || !duration.isFinite ||
        !position.isFinite || position < 0 || duration <= position) return null;
    return ((duration-position)/60000).ceil();
  }

  static String continueMetadata(Map<String,dynamic> item) {
    final episode = item['episode_label']?.toString().trim() ?? '';
    final remaining = remainingMinutes(item);
    return [if (episode.isNotEmpty) episode,
      if (remaining != null) '$remaining دقیقه مانده'].join(' • ');
  }

  /// Dismiss the shelf item without erasing watch progress or viewing history.
  static Future<void> dismissFromContinue(SharedPreferences prefs, String keyValue) async {
    final entries = read(prefs);
    final index = entries.indexWhere((e) => e['key'] == keyValue);
    if (index < 0) return;
    entries[index]['continue_hidden'] = true;
    await prefs.setString(key, jsonEncode(entries));
    revision.value++;
  }

  static Future<void> record(SharedPreferences prefs, Map<String, dynamic> item) async {
    final entries = read(prefs)..removeWhere((e) => e['key'] == item['key']);
    entries.insert(0, item);
    await prefs.setString(key, jsonEncode(entries.take(100).toList()));
    revision.value++;
  }

  static Future<void> remove(SharedPreferences prefs, String keyValue) async {
    final entries = read(prefs)..removeWhere((e) => e['key'] == keyValue);
    await prefs.setString(key, jsonEncode(entries));
    revision.value++;
  }

  static Future<void> clear(SharedPreferences prefs) async {
    await prefs.remove(key);
    revision.value++;
  }

  static double progress(Map<String, dynamic> item) {
    final duration = item['duration'];
    final position = item['position'];
    return duration is num && position is num && duration.isFinite &&
        position.isFinite && duration > 0 ? (position/duration).clamp(0.0,1.0).toDouble() : 0;
  }
}
