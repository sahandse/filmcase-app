import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../models/filmcase_models.dart';
import '../storage/auth_storage.dart';
import 'api_constants.dart';

/// HTTP client for the Filmcase API with auth token injection.
@lazySingleton
class ApiClient {
  ApiClient({required AuthStorage authStorage})
      : _authStorage = authStorage,
        _dio = Dio(BaseOptions(
          baseUrl: ApiConstants.baseApiUrl,
          followRedirects: false,
          connectTimeout: const Duration(seconds: ApiConstants.connectTimeoutSeconds),
          receiveTimeout: const Duration(seconds: ApiConstants.readTimeoutSeconds),
          sendTimeout: const Duration(seconds: ApiConstants.writeTimeoutSeconds),
          headers: {
            'Accept': 'application/json',
            'Accept-Language': 'fa-IR,fa;q=0.9,en;q=0.8',
            'User-Agent': 'FilmCase-Flutter/1.0',
          },
        )) {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _authStorage.readToken();
        if (token != null && token.isNotEmpty &&
            options.uri.origin == Uri.parse(ApiConstants.baseApiUrl).origin) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ));
    // Do not log request URLs or response bodies containing account or media credentials.
  }

  final Dio _dio;
  final AuthStorage _authStorage;

  final ValueNotifier<Map<String, RawApiResponse>> rawResponses =
      ValueNotifier<Map<String, RawApiResponse>>({});

  Future<RawApiResponse> getRaw(
    String pathOrUrl, {
    Map<String, String> queryParams = const {},
    String? recordKey,
  }) async {
    final start = DateTime.now().millisecondsSinceEpoch;
    final endpointKey = recordKey ?? _normalizeEndpointKey(pathOrUrl, queryParams);
    final fullUrl = _buildUrl(pathOrUrl);

    RawApiResponse result;
    try {
      final response = await _dio.get<String>(
        fullUrl,
        queryParameters: queryParams.isEmpty ? null : queryParams,
        options: Options(responseType: ResponseType.plain),
      );
      final elapsed = DateTime.now().millisecondsSinceEpoch - start;
      final body = response.data ?? '';
      final pretty = body.length <= 32768 ? body : '';
      result = RawApiResponse(
        endpoint: endpointKey,
        requestUrl: response.requestOptions.uri.toString(),
        statusCode: response.statusCode ?? 0,
        durationMs: elapsed,
        rawBody: body,
        prettyBody: pretty,
        errorMessage: (response.statusCode ?? 0) >= 200 && (response.statusCode ?? 0) < 300
            ? null
            : 'خطای سرور (${response.statusCode}). لطفاً دوباره تلاش کنید.',
      );
    } on DioException catch (e) {
      final elapsed = DateTime.now().millisecondsSinceEpoch - start;
      String msg;
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          msg = 'پاسخ‌دهی سرور بیش از حد طول کشید. دوباره تلاش کنید.';
          break;
        case DioExceptionType.connectionError:
          msg = 'اتصال اینترنت برقرار نیست یا آدرس سرور در دسترس نمی‌باشد.';
          break;
        default:
          msg = e.response?.statusCode == 401 ? 'نشست ورود منقضی شده است. دوباره وارد شوید.' : e.response?.statusCode == 403 ? 'دسترسی به این بخش مجاز نیست.' : 'خطای دریافت پاسخ سرور';
      }
      result = RawApiResponse(
        endpoint: endpointKey,
        requestUrl: fullUrl,
        statusCode: e.response?.statusCode ?? 0,
        durationMs: elapsed,
        rawBody: e.response?.data?.toString() ?? '',
        prettyBody: '',
        errorMessage: msg,
      );
    } catch (e) {
      final elapsed = DateTime.now().millisecondsSinceEpoch - start;
      result = RawApiResponse(
        endpoint: endpointKey,
        requestUrl: fullUrl,
        statusCode: 0,
        durationMs: elapsed,
        rawBody: '',
        prettyBody: '',
        errorMessage: 'خطای غیرمنتظره در ارتباط با سرور',
      );
    }

    if (Uri.parse(fullUrl).path.contains('/auth/') || Uri.parse(fullUrl).path.contains('/sync')) return result;
    final current = Map<String, RawApiResponse>.from(rawResponses.value);
    current.remove(endpointKey);
    if(result.rawBody.length<=32768)current[endpointKey] = result;
    while (current.length > 6) {
      current.remove(current.keys.first);
    }
    rawResponses.value = current;
    return result;
  }

  Future<RawApiResponse> postRaw(
    String pathOrUrl, {
    Map<String, dynamic>? body,
    Map<String, String> queryParams = const {},
    String? recordKey,
  }) async {
    final start = DateTime.now().millisecondsSinceEpoch;
    final endpointKey = recordKey ?? _normalizeEndpointKey(pathOrUrl, queryParams);
    String fullUrl = _buildUrl(pathOrUrl);

    RawApiResponse result;
    try {
      final response = await _dio.post<String>(
        fullUrl,
        data: body,
        queryParameters: queryParams.isEmpty ? null : queryParams,
        options: Options(responseType: ResponseType.plain, headers: {'Content-Type': 'application/json'}),
      );
      final elapsed = DateTime.now().millisecondsSinceEpoch - start;
      final rawBody = response.data ?? '';
      final pretty = rawBody.length <= 32768 ? rawBody : '';
      result = RawApiResponse(
        endpoint: endpointKey,
        requestUrl: response.requestOptions.uri.toString(),
        statusCode: response.statusCode ?? 0,
        durationMs: elapsed,
        rawBody: rawBody,
        prettyBody: pretty,
        errorMessage: (response.statusCode ?? 0) >= 200 && (response.statusCode ?? 0) < 300
            ? null
            : 'خطای سرور (${response.statusCode}). لطفاً دوباره تلاش کنید.',
      );
    } on DioException catch (e) {
      final elapsed = DateTime.now().millisecondsSinceEpoch - start;
      String msg;
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          msg = 'پاسخ‌دهی سرور بیش از حد طول کشید. دوباره تلاش کنید.';
          break;
        case DioExceptionType.connectionError:
          msg = 'اتصال اینترنت برقرار نیست یا آدرس سرور در دسترس نمی‌باشد.';
          break;
        default:
          msg = e.response?.statusCode == 401 ? 'نشست ورود منقضی شده است. دوباره وارد شوید.' : e.response?.statusCode == 403 ? 'دسترسی به این بخش مجاز نیست.' : 'خطای دریافت پاسخ سرور';
      }
      result = RawApiResponse(
        endpoint: endpointKey,
        requestUrl: fullUrl,
        statusCode: e.response?.statusCode ?? 0,
        durationMs: elapsed,
        rawBody: e.response?.data?.toString() ?? '',
        prettyBody: '',
        errorMessage: msg,
      );
    } catch (e) {
      final elapsed = DateTime.now().millisecondsSinceEpoch - start;
      result = RawApiResponse(
        endpoint: endpointKey,
        requestUrl: fullUrl,
        statusCode: 0,
        durationMs: elapsed,
        rawBody: '',
        prettyBody: '',
        errorMessage: 'خطای غیرمنتظره در ارتباط با سرور',
      );
    }

    if (Uri.parse(fullUrl).path.contains('/auth/') || Uri.parse(fullUrl).path.contains('/sync')) return result;
    final current = Map<String, RawApiResponse>.from(rawResponses.value);
    current.remove(endpointKey);
    if(result.rawBody.length<=32768)current[endpointKey] = result;
    while (current.length > 6) {
      current.remove(current.keys.first);
    }
    rawResponses.value = current;
    return result;
  }

  Future<RawApiResponse> deleteRaw(
    String pathOrUrl,
  ) async {
    final start = DateTime.now().millisecondsSinceEpoch;
    final endpointKey = _normalizeEndpointKey(pathOrUrl, const {});
    final fullUrl = _buildUrl(pathOrUrl);
    try {
      final response = await _dio.delete<String>(
        fullUrl,
        options: Options(responseType: ResponseType.plain),
      );
      return RawApiResponse(
        endpoint: endpointKey,
        requestUrl: response.requestOptions.uri.toString(),
        statusCode: response.statusCode ?? 0,
        durationMs: DateTime.now().millisecondsSinceEpoch - start,
        rawBody: response.data ?? '',
        prettyBody: '',
        errorMessage: null,
      );
    } on DioException catch (e) {
      return RawApiResponse(
        endpoint: endpointKey,
        requestUrl: fullUrl,
        statusCode: e.response?.statusCode ?? 0,
        durationMs: DateTime.now().millisecondsSinceEpoch - start,
        rawBody: e.response?.data?.toString() ?? '',
        prettyBody: '',
        errorMessage: e.response?.statusCode == 401
            ? 'نشست ورود منقضی شده است. دوباره وارد شوید.'
            : 'حذف انجام نشد',
      );
    } catch (_) {
      return RawApiResponse(
        endpoint: endpointKey,
        requestUrl: fullUrl,
        statusCode: 0,
        durationMs: DateTime.now().millisecondsSinceEpoch - start,
        rawBody: '',
        prettyBody: '',
        errorMessage: 'خطای غیرمنتظره در ارتباط با سرور',
      );
    }
  }

  Future<T> getJson<T>(
    String path, {
    Map<String, String> queryParams = const {},
    T Function(dynamic)? parser,
  }) async {
    final resp = await getRaw(path, queryParams: queryParams);
    if (!resp.isSuccessful) {
      throw Exception(resp.errorMessage ?? 'request failed');
    }
    final decoded = resp.rawBody.isEmpty ? null : jsonDecode(resp.rawBody);
    if (parser != null) return parser(decoded);
    return decoded as T;
  }

  String _buildUrl(String pathOrUrl) {
    if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
      return pathOrUrl;
    }
    if (pathOrUrl.startsWith('/')) {
      return '${ApiConstants.baseApiUrl}$pathOrUrl';
    }
    return '${ApiConstants.baseApiUrl}/$pathOrUrl';
  }

  String _normalizeEndpointKey(String pathOrUrl, Map<String, String> queryParams) {
    var stripped = pathOrUrl;
    if (stripped.startsWith(ApiConstants.baseApiUrl)) {
      stripped = stripped.substring(ApiConstants.baseApiUrl.length);
    }
    if (stripped.isEmpty) stripped = '/';
    if (queryParams.isEmpty) return stripped;
    final suffix = queryParams.entries
        .where((e) => e.value.trim().isNotEmpty)
        .map((e) => '${e.key}=${e.value}')
        .join('&');
    if (suffix.isEmpty) return stripped;
    return stripped.contains('?') ? '$stripped&$suffix' : '$stripped?$suffix';
  }
}
