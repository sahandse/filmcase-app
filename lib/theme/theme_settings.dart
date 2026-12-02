import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
class ThemeSettings extends ValueNotifier<ThemeMode> {
  ThemeSettings._() : super(ThemeMode.dark);
  static final instance = ThemeSettings._();
  static const _key = 'filmcase_theme';
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final mode = prefs.getString(_key);
    value = ThemeMode.values.firstWhere((v) => v.name == mode, orElse: () => ThemeMode.dark);
  }
  Future<void> setMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_key, mode.name)) throw StateError('Theme was not saved');
    value = mode;
  }
}
