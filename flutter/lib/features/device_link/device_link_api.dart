import 'dart:convert';
import 'package:dio/dio.dart';
import '../../core/api/api_constants.dart';
import '../../core/di/injection_container.dart';
import '../auth/auth_repository.dart';

class DeviceLinkApi {
  final Dio _dio = Dio(BaseOptions(baseUrl: ApiConstants.baseApiUrl + '/auth/device', connectTimeout: const Duration(seconds: 10), receiveTimeout: const Duration(seconds: 12), followRedirects: false, responseType: ResponseType.plain, headers: {'Accept': 'application/json', 'Content-Type': 'application/json'}));

  Future<Map<String,dynamic>> request(String action, Map<String,dynamic> body, {bool authenticated = false}) async {
    final headers = <String,dynamic>{};
    if (authenticated) {
      final token = await sl<AuthRepository>().token();
      if (token == null || token.isEmpty) throw Exception('ابتدا وارد حساب شوید');
      headers['Authorization'] = 'Bearer $token';
    }
    try {
      final response = await _dio.post<String>(ApiConstants.baseApiUrl + '/auth/device' + action, data: body, options: Options(headers: headers));
      final raw = jsonDecode(response.data ?? '');
      if (raw is! Map || raw['data'] is! Map) throw Exception('پاسخ نامعتبر سرور');
      return Map<String,dynamic>.from(raw['data'] as Map);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 404) throw Exception(action == '/start' ? 'سرویس اتصال هنوز در سایت فعال نیست' : 'کد اتصال یافت نشد');
      if (status == 501) throw Exception('سرویس اتصال هنوز در سایت فعال نیست');
      if (status == 409) throw Exception('کد اتصال قبلاً استفاده شده است');
      if (status == 429) throw Exception('درخواست بیش از حد؛ دوباره تلاش کنید');
      if (status == 410) throw Exception('کد اتصال منقضی شده است');
      if (status == 401 || status == 403) throw Exception('درخواست یا نشست معتبر نیست');
      throw Exception('ارتباط با سرویس اتصال برقرار نشد');
    }
  }
  Future<Map<String,dynamic>> start() => request('/start', {'device_name':'Filmcase Android TV'});
  Future<Map<String,dynamic>> poll(String secret) => request('/poll', {'device_code':secret});
  Future<Map<String,dynamic>> approve(String code) => request('/approve', {'user_code':code}, authenticated:true);
}
