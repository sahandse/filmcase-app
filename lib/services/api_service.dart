import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/title_item.dart';
import '../models/home_feed.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final bool isOffline;
  final bool isTimeout;

  const ApiException(
    this.message, {
    this.statusCode,
    this.isOffline = false,
    this.isTimeout = false,
  });

  @override
  String toString() => message;
}

class _CacheEntry {
  final Map<String, dynamic> data;
  final DateTime expiresAt;
  _CacheEntry(this.data, this.expiresAt);
  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

/// The deployed Filmcase API is the only authoritative catalog.
class ApiService {
  static const String baseUrl = String.fromEnvironment(
    'FILMCASE_API_URL', defaultValue: 'https://filmcase.ir/api.php',
  );
  final http.Client _client;
  final Uri _base;
  final Duration timeout;
  final Duration cacheTtl;
  final int maxRetries;
  final Map<String, Future<Map<String, dynamic>>> _pending = {};
  final Map<String, _CacheEntry> _cache = {};

  ApiService({
    http.Client? client,
    String? endpoint,
    this.timeout = const Duration(seconds: 12),
    this.cacheTtl = const Duration(minutes: 5),
    this.maxRetries = 0,
  })  : _client = client ?? http.Client(),
        _base = Uri.parse(endpoint ?? baseUrl) {
    if (!_base.hasAuthority || _base.userInfo.isNotEmpty ||
        !['https', 'http'].contains(_base.scheme)) {
      throw const FormatException('Invalid Filmcase API URL');
    }
  }

  void clearCache() => _cache.clear();

  Future<Map<String, dynamic>> _get(
    String route, [
    Map<String, String> params = const {},
    bool forceRefresh = false,
  ]) async {
    final uri = _base.replace(queryParameters: {..._base.queryParameters, ...params, 'route': route});
    final key = uri.toString();
    if (!forceRefresh && cacheTtl > Duration.zero) {
      final cached = _cache[key];
      if (cached != null && !cached.isExpired) {
        return cached.data;
      }
    }
    final existing = _pending[key];
    if (existing != null) return existing;
    final request = _requestWithRetry(uri).then((data) {
      if (cacheTtl > Duration.zero) {
        _cache[key] = _CacheEntry(data, DateTime.now().add(cacheTtl));
      }
      return data;
    });
    _pending[key] = request;
    try {
      return await request;
    } finally {
      if (identical(_pending[key], request)) _pending.remove(key);
    }
  }

  Future<Map<String, dynamic>> _requestWithRetry(Uri uri) async {
    for (int attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        return await _request(uri);
      } on TimeoutException {
        if (attempt == maxRetries) rethrow;
      } on SocketException {
        if (attempt == maxRetries) {
          throw const ApiException(
            'اتصال به اینترنت برقرار نیست.',
            isOffline: true,
          );
        }
      } on http.ClientException catch (e) {
        final isServerError = e.message.contains('API HTTP 5');
        if (!isServerError || attempt == maxRetries) rethrow;
      }
      await Future.delayed(Duration(milliseconds: 300 * (attempt + 1)));
    }
    throw const ApiException('خطای ناشناخته در ارتباط با سرور');
  }

  Future<Map<String, dynamic>> _request(Uri uri) async {
    final res = await _client.get(uri, headers: {'Accept': 'application/json'}).timeout(timeout);
    if (res.statusCode != 200) throw http.ClientException('API HTTP ${res.statusCode}', uri);
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    if (data is! Map<String, dynamic> || data.containsKey('error')) {
      throw const FormatException('Invalid Filmcase response');
    }
    return data;
  }

  dynamic _normalize(dynamic value, [String key = '']) {
    if (value is Map<String, dynamic>) {
      return value.map((k, v) => MapEntry(k, _normalize(v, k)));
    }
    if (value is List) return value.map((v) => _normalize(v)).toList();
    if (value is String) {
      if (value.trim() == 'N/A' || value.trim().isEmpty) return null;
      if (['poster', 'backdrop', 'trailer', 'stream_url', 'download_url', 'purchase_url', 'image', 'image_mobile', 'image_web', 'image_tv'].contains(key)) {
        final uri = _base.resolve(value);
        if (!['http', 'https'].contains(uri.scheme) || uri.userInfo.isNotEmpty) return null;
        return uri.toString();
      }
    }
    return value;
  }

  TitleItem _title(dynamic raw) {
    if (raw is! Map<String, dynamic>) throw const FormatException('Invalid catalog title');
    final normalized = _normalize(raw) as Map<String, dynamic>;
    final title = TitleItem.fromJson(normalized);
    if (title.id <= 0) throw const FormatException('Invalid title ID');
    return title;
  }

  List<TitleItem> _items(dynamic raw) {
    if (raw is! List) throw const FormatException('Missing catalog items');
    return raw.map(_title).toList();
  }

  Future<HomeFeed> getHomeLayout() async => HomeFeed.fromJson(_normalize(await _get('home')) as Map<String, dynamic>);

  Future<Map<String, List<TitleItem>>> getHomeFeed() async {
    final data = await _get('home');
    return {for (final key in ['latest', 'movies', 'series', 'dubbed', 'episodes'])
      key: _items(data[key] ?? [])};
  }

  Future<List<TitleItem>> searchCatalog({String query = '', String kind = '', String language = '', String genre = '', String country = '', int page = 1, Map<String, String> filters = const {}}) async {
    final data = await _get('catalog', {
      'q': query.trim(), 'kind': kind, 'language': language,
      'genre': genre, 'country': country, 'page': '$page', 'limit': '48',
      for (final key in ['kind','language','genre','country','year','access','sort','min_rating','max_rating','quality','rated'])
        if (filters.containsKey(key)) key: filters[key]!,
    });
    return _items(data['items']);
  }

  Future<Map<String, dynamic>> getPublicFeed(String route, [Map<String, String> params = const {}]) async {
    if (!['catalog', 'facets', 'home', 'news', 'calendar', 'boxoffice'].contains(route)) {
      throw ArgumentError.value(route, 'route', 'Not a public feed');
    }
    return _normalize(await _get(route, params)) as Map<String, dynamic>;
  }

  Future<TitleItem?> getTitleDetail(int id) async {
    try {
      final data = await _get('title', {'id': '$id'});
      return _title(data);
    } on http.ClientException catch (e) {
      if (e.message == 'API HTTP 404') return null;
      rethrow;
    }
  }

  Future<void> submitTitleRequest({
    required String name,
    String kind = 'any',
    String? email,
    String? note,
  }) async {
    // Public form, but the legacy API still enforces the session CSRF token.
    // Fetch the session token and reuse its cookie for the write so no
    // endpoint has to be exempted from CSRF protection.
    final sessionUri = _base.replace(queryParameters: {..._base.queryParameters, 'route': 'session'});
    final sessionRes = await _client
        .get(sessionUri, headers: {'Accept': 'application/json'})
        .timeout(timeout);
    if (sessionRes.statusCode != 200) {
      throw ApiException('خطا در آماده‌سازی نشست (${sessionRes.statusCode})', statusCode: sessionRes.statusCode);
    }
    final sessionData = jsonDecode(utf8.decode(sessionRes.bodyBytes));
    final csrf = sessionData is Map ? (sessionData['csrf']?.toString() ?? '') : '';
    if (csrf.isEmpty) throw const ApiException('نشست معتبر نیست؛ دوباره تلاش کنید.');
    final cookieHeader = (sessionRes.headers['set-cookie'] ?? '')
        .split(',')
        .map((part) => part.split(';').first.trim())
        .where((part) => part.contains('='))
        .join('; ');

    final uri = _base.replace(queryParameters: {..._base.queryParameters, 'route': 'title-request'});
    final body = <String, dynamic>{
      'name': name,
      'kind': kind,
      if (email != null && email.isNotEmpty) 'email': email,
      if (note != null && note.isNotEmpty) 'note': note,
    };
    final res = await _client
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'X-CSRF-Token': csrf,
            if (cookieHeader.isNotEmpty) 'Cookie': cookieHeader,
          },
          body: jsonEncode(body),
        )
        .timeout(timeout);
    if (res.statusCode != 200) {
      throw ApiException('خطا در ارسال درخواست (${res.statusCode})', statusCode: res.statusCode);
    }
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    if (data is! Map<String, dynamic> || data['ok'] != true) {
      throw ApiException((data is Map ? data['error']?.toString() : null) ?? 'ارسال درخواست ناموفق بود.');
    }
  }

  void close() => _client.close();
}
