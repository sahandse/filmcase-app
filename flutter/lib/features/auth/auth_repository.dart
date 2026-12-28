import 'dart:convert';

import 'package:injectable/injectable.dart';

import '../../core/api/api_client.dart';
import '../../core/storage/auth_storage.dart';

class AuthUser {
  AuthUser({required this.id, required this.name, required this.email, this.birthdate});
  final int id;
  final String name;
  final String email;

  /// ISO date (yyyy-MM-dd). The server uses it to allow ads for adults.
  final String? birthdate;

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
        name: (json['name'] ?? '').toString(),
        email: (json['email'] ?? '').toString(),
        birthdate: json['birthdate']?.toString(),
      );
}

/// Account authentication and profile operations.
@lazySingleton
class AuthRepository {
  AuthRepository({required ApiClient api, required AuthStorage storage})
      : _api = api,
        _storage = storage;

  final ApiClient _api;
  final AuthStorage _storage;

  Future<String?> token() => _storage.readToken();
  Future<bool> isLoggedIn() async => (await token())?.isNotEmpty == true;

  Future<AuthUser> login(String email, String password) async {
    final resp = await _api.postRaw('/auth/login', body: {
      'email': email,
      'password': password,
    });
    if (!resp.isSuccessful) {
      throw Exception(resp.errorMessage ?? 'ورود ناموفق بود');
    }
    return _handleAuthResponse(resp.rawBody);
  }

  Future<AuthUser> loginWithGoogle(String idToken) async {
    final resp = await _api.postRaw('/auth/google', body: {'id_token': idToken});
    if (!resp.isSuccessful) throw Exception(resp.errorMessage ?? 'ورود گوگل ناموفق بود');
    return _handleAuthResponse(resp.rawBody);
  }

  Future<AuthUser> loginWithTelegram(Map<String, dynamic> data) async {
    final resp = await _api.postRaw('/auth/telegram', body: data);
    if (!resp.isSuccessful) throw Exception(resp.errorMessage ?? 'ورود تلگرام ناموفق بود');
    return _handleAuthResponse(resp.rawBody);
  }

  Future<String> startSms(String phone) async {
    final resp = await _api.postRaw('/auth/sms/start', body: {'phone': phone});
    if (!resp.isSuccessful) throw Exception(resp.errorMessage ?? 'ارسال کد ناموفق بود');
    final decoded = jsonDecode(resp.rawBody);
    final map = decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
    final data = map['data'] is Map ? Map<String, dynamic>.from(map['data']) : map;
    return (data['fallback_code'] ?? '').toString();
  }

  Future<AuthUser> verifySms(String phone, String code) async {
    final resp = await _api.postRaw('/auth/sms/verify', body: {'phone': phone, 'code': code});
    if (!resp.isSuccessful) throw Exception(resp.errorMessage ?? 'کد ورود نامعتبر است');
    return _handleAuthResponse(resp.rawBody);
  }

  Future<AuthUser> register(String name, String email, String password, {String? birthdate}) async {
    final resp = await _api.postRaw('/auth/register', body: {
      'name': name,
      'email': email,
      'password': password,
      'password_confirmation': password,
      if (birthdate != null && birthdate.isNotEmpty) 'birthdate': birthdate,
    });
    if (!resp.isSuccessful) {
      throw Exception(resp.errorMessage ?? 'ثبت‌نام ناموفق بود');
    }
    return _handleAuthResponse(resp.rawBody);
  }

  Future<AuthUser> acceptDeviceLogin(String raw) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map || decoded['data'] is! Map || decoded['data']['user'] is! Map) throw Exception('اطلاعات حساب معتبر نیست');
    return _handleAuthResponse(raw);
  }

  Future<AuthUser> _handleAuthResponse(String raw) async {
    final decoded = jsonDecode(raw);
    final map = decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
    final data = map['data'] is Map ? Map<String, dynamic>.from(map['data']) : map;
    final token = (data['token'] ?? data['access_token'] ?? map['token'])?.toString();
    if (token == null || token.trim().isEmpty) throw Exception('سرور نشست ورود معتبر برنگرداند');
    await _storage.writeToken(token);
    final userRaw = data['user'];
    final user = userRaw is Map
        ? AuthUser.fromJson(Map<String, dynamic>.from(userRaw))
        : AuthUser(id: 0, name: '', email: '');
    await _storage.writeUserJson(jsonEncode(userRaw ?? {}));
    return user;
  }

  /// Saves the account profile (name and/or birthdate).
  Future<AuthUser> updateProfile({String? name, String? birthdate, bool clearBirthdate = false}) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (clearBirthdate) {
      body['birthdate'] = null;
    } else if (birthdate != null) {
      body['birthdate'] = birthdate;
    }
    final resp = await _api.postRaw('/auth/profile', body: body);
    if (!resp.isSuccessful) {
      throw Exception(resp.errorMessage ?? 'ذخیره پروفایل ناموفق بود');
    }
    final decoded = jsonDecode(resp.rawBody);
    final map = decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
    final data = map['data'] is Map ? Map<String, dynamic>.from(map['data'] as Map) : map;
    if (data.isNotEmpty) await _storage.writeUserJson(jsonEncode(data));
    final userRaw = data['user'] ?? data;
    if (userRaw is Map) return AuthUser.fromJson(Map<String, dynamic>.from(userRaw));
    return AuthUser(id: 0, name: name ?? '', email: '');
  }

  /// Saves the birthdate on the account (ISO yyyy-MM-dd), or clears it.
  Future<void> saveBirthdate(String? isoDate) async {
    await updateProfile(birthdate: isoDate);
  }

  Future<void> logout() async {
    final t = await token();
    if (t != null && t.isNotEmpty) {
      try {
        await _api.postRaw('/auth/logout');
      } catch (_) {}
    }
    await _storage.clearToken();
  }

  Future<AuthUser?> me() async {
    final t = await token();
    if (t == null || t.isEmpty) return null;
    try {
      final resp = await _api.getRaw('/auth/me');
      if (resp.statusCode == 401) { await _storage.clearToken(); return null; }
      if (!resp.isSuccessful) return null;
      final decoded = jsonDecode(resp.rawBody);
      final map = decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
      final data = map['data'] is Map ? Map<String, dynamic>.from(map['data']) : map;
      final userRaw = data['user'] ?? data;
      if (userRaw is Map) {
        await _storage.writeUserJson(jsonEncode(userRaw));
        return AuthUser.fromJson(Map<String, dynamic>.from(userRaw));
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
