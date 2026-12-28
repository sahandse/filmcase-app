import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Token storage. Improves on Kotlin (which used plain SharedPreferences)
/// by using flutter_secure_storage for the bearer token.
@lazySingleton
class AuthStorage {
  AuthStorage(this._prefs, this._secure);
  final SharedPreferences _prefs;
  final FlutterSecureStorage _secure;
  final sessionRevision = ValueNotifier<int>(0);

  static const String _tokenKey = 'filmcase_auth_token';
  static const String _userKey = 'filmcase_user';

  Future<String?> readToken() async {
    try {
      final t = await _secure.read(key: _tokenKey);
      if (t != null && t.isNotEmpty) { await _prefs.remove(_tokenKey); return t; }
      final legacy = _prefs.getString(_tokenKey);
      if (legacy != null && legacy.isNotEmpty) {
        await _secure.write(key: _tokenKey, value: legacy);
        await _prefs.remove(_tokenKey);
        return legacy;
      }
    } catch (_) {}
    return null;
  }

  Future<void> writeToken(String token) async {
    await _secure.write(key: _tokenKey, value: token);
    await _prefs.remove(_tokenKey);
    sessionRevision.value++;
  }

  Future<void> clearToken() async {
    await _secure.delete(key: _tokenKey);
    await _prefs.remove(_tokenKey);
    await _prefs.remove(_userKey);
    sessionRevision.value++;
  }

  Future<void> writeUserJson(String json) async => _prefs.setString(_userKey, json);
  String? readUserJson() => _prefs.getString(_userKey);
}
