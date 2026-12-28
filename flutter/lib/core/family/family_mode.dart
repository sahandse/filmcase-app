import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../di/injection_container.dart';
import '../models/filmcase_models.dart';
import '../notifications/new_episodes_notifier.dart';

class FamilyMode {
  static final enabled = ValueNotifier<bool>(false);
  static const _modeKey = 'filmcase_family_mode';
  static const _pinKey = 'filmcase_family_pin';
  static int _failures = 0;
  static DateTime? _blockedUntil;
  static final _approved = <String>{};

  static Future<void> init() async {
    enabled.value = sl<SharedPreferences>().getBool(_modeKey) ?? false;
  }

  static bool allows(MediaTitle title) {
    if (!enabled.value) return true;
    final rating = (title.ageRating ?? '').trim().toUpperCase();
    if (const {'G', 'PG', 'P', 'TV-Y', 'TV-Y7', 'TV-Y7-FV', 'TV-G', 'TV-PG', 'U', '7', '6', '0'}.contains(rating)) return true;
    // Family and animation genres stay visible for kids when no age rating is set.
    if (rating.isEmpty) {
      const familyGenres = {'انیمیشن', 'خانوادگی', 'کودک', 'animation', 'family', 'kids'};
      return title.genres.any((g) => familyGenres.contains(g.name.trim().toLowerCase()));
    }
    return false;
  }

  static void approve(String url, MediaTitle title) {
    if (allows(title)) _approved.add(url);
  }
  static bool canPlay(String? url) => !enabled.value || (url != null && _approved.contains(url));

  static Future<bool> activate(String pin) async {
    if (!RegExp(r'^\d{6}$').hasMatch(pin) || enabled.value) return false;
    final storage = sl<FlutterSecureStorage>();
    final existing = await storage.read(key: _pinKey);
    if (existing != null && existing != pin) return false;
    await storage.write(key: _pinKey, value: pin);
    if (!await sl<SharedPreferences>().setBool(_modeKey, true)) return false;
    _approved.clear();
    enabled.value = true;
    await NewEpisodesNotifier.familyModeChanged(true);
    return true;
  }

  static Future<bool> deactivate(String pin) async {
    if (_blockedUntil != null && DateTime.now().isBefore(_blockedUntil!)) return false;
    final saved = await sl<FlutterSecureStorage>().read(key: _pinKey);
    if (saved == null || saved != pin) {
      if (++_failures >= 5) { _blockedUntil = DateTime.now().add(const Duration(minutes: 5)); _failures = 0; }
      return false;
    }
    if (!await sl<SharedPreferences>().setBool(_modeKey, false)) return false;
    _failures = 0;
    _approved.clear();
    enabled.value = false;
    await NewEpisodesNotifier.familyModeChanged(false);
    return true;
  }
}
