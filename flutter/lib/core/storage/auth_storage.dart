import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Token storage. Improves on Kotlin (which used plain SharedPreferences)
/// by using flutter_secure_storage for the bearer token.
class AuthStorage {
  AuthStorage(this._prefs, this._secure);
  final SharedPreferences _prefs;
  final FlutterSecureStorage _secure;

  static const String _tokenKey = 'filmcase_auth_token';
  static const String _userKey = 'filmcase_user';

  Future<String?> readToken() async {
    try {
      final t = await _secure.read(key: _tokenKey);
      if (t != null && t.isNotEmpty) return t;
    } catch (_) {}
    return _prefs.getString(_tokenKey);
  }

  Future<void> writeToken(String token) async {
    await _secure.write(key: _tokenKey, value: token);
    await _prefs.setString(_tokenKey, token);
  }

  Future<void> clearToken() async {
    await _secure.delete(key: _tokenKey);
    await _prefs.remove(_tokenKey);
    await _prefs.remove(_userKey);
  }

  Future<void> writeUserJson(String json) async => _prefs.setString(_userKey, json);
  String? readUserJson() => _prefs.getString(_userKey);
}
