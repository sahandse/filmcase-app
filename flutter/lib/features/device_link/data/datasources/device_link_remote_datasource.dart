import 'dart:convert';

import 'package:filmcase/core/api/api_client.dart';
import 'package:filmcase/features/auth/domain/repository/auth_repository.dart';
import 'package:injectable/injectable.dart';

/// ارتباط با سرویس اتصال دستگاه در API.
@lazySingleton
class DeviceLinkRemoteDataSource {
  DeviceLinkRemoteDataSource({
    required ApiClient api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final ApiClient _api;
  final AuthRepository _auth;

  Future<bool> isLoggedIn() => _auth.isLoggedIn();

  Future<Map<String, dynamic>> request(
    String action,
    Map<String, dynamic> body, {
    bool authenticated = false,
  }) async {
    if (authenticated) {
      final token = await _auth.token();
      if (token == null || token.isEmpty) throw Exception('ابتدا وارد حساب شوید');
    }
    final resp = await _api.postRaw('/auth/device$action', body: body);
    if (resp.isSuccessful) {
      dynamic raw;
      try {
        raw = jsonDecode(resp.rawBody);
      } catch (_) {
        raw = null;
      }
      if (raw is! Map || raw['data'] is! Map) throw Exception('پاسخ نامعتبر سرور');
      return Map<String, dynamic>.from(raw['data'] as Map);
    }
    final status = resp.statusCode;
    if (status == 404) {
      throw Exception(action == '/start' ? 'سرویس اتصال هنوز در سایت فعال نیست' : 'کد اتصال یافت نشد');
    }
    if (status == 501) throw Exception('سرویس اتصال هنوز در سایت فعال نیست');
    if (status == 409) throw Exception('کد اتصال قبلاً استفاده شده است');
    if (status == 429) throw Exception('درخواست بیش از حد؛ دوباره تلاش کنید');
    if (status == 410) throw Exception('کد اتصال منقضی شده است');
    if (status == 401 || status == 403) throw Exception('درخواست یا نشست معتبر نیست');
    throw Exception('ارتباط با سرویس اتصال برقرار نشد');
  }

  Future<Map<String, dynamic>> start() =>
      request('/start', {'device_name': 'Filmcase Android TV'});

  Future<Map<String, dynamic>> poll(String secret) =>
      request('/poll', {'device_code': secret});

  Future<Map<String, dynamic>> approve(String code) =>
      request('/approve', {'user_code': code}, authenticated: true);
}
