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
    final duration = (item['duration'] as num?) ?? 0;
    final position = (item['position'] as num?) ?? 0;
    return duration > 0 ? (position / duration).clamp(0.0, 1.0).toDouble() : 0;
  }
}
