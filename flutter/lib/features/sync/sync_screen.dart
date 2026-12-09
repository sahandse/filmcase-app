import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import '../../core/api/api_constants.dart';
import '../../core/di/service_locator.dart';
import '../auth/auth_repository.dart';

class SyncScreen extends StatefulWidget {
  const SyncScreen({super.key});
  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  final _prefs = sl<SharedPreferences>();
  bool _busy = false;
  String? _message;
  int? _remoteCount;
  final _dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 15), receiveTimeout: const Duration(seconds: 20), followRedirects: false, responseType: ResponseType.plain));

  Future<Options> _options() async {
    final token = await sl<AuthRepository>().token();
    if (token == null || token.isEmpty) throw Exception('ابتدا وارد حساب کاربری شوید.');
    return Options(headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json', 'Content-Type': 'application/json'});
  }

  Future<void> _sync({required bool upload}) async {
    if (_busy) return;
    setState(() { _busy = true; _message = null; });
    try {
      final options = await _options();
      final local = (_prefs.getStringList('filmcase_saved_titles') ?? []).toSet();
      final response = await _dio.get<String>(ApiConstants.baseApiUrl + '/watchlist', options: options);
      final raw = jsonDecode(response.data ?? '');
      if (raw is! Map || raw['data'] is! List) throw Exception('ساختار پاسخ سرور معتبر نیست.');
      final remote = <String>{};
      for (final item in raw['data'] as List) {
        final key = item is String ? item : item is Map ? (item['title_key'] ?? item['detail_key'] ?? item['slug'])?.toString() : null;
        if (key == null || key.trim().isEmpty) throw Exception('شناسه عنوان در پاسخ سرور موجود نیست.');
        remote.add(key);
      }
      final merged = {...local, ...remote};
      if (upload) {
        await _dio.post<String>(ApiConstants.baseApiUrl + '/watchlist/sync', data: {'title_keys': merged.toList()}, options: options);
      }
      final latest = _prefs.getStringList('filmcase_saved_titles') ?? [];
      await _prefs.setStringList('filmcase_saved_titles', {...latest, ...merged}.toList());
      if (!mounted) return;
      setState(() {
        _remoteCount = upload ? merged.length : remote.length;
        _message = upload ? 'لیست تماشا با سرور همگام شد.' : 'لیست تماشای سرور به دستگاه اضافه شد.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _message = e is DioException ? 'ارتباط با API همگام‌سازی ناموفق بود. وضعیت حساب و سرور را بررسی کنید.' : e.toString().replaceFirst('Exception: ', ''));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('همگام‌سازی')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      const Icon(Icons.cloud_sync_outlined, size: 64),
      const SizedBox(height: 16),
      const Text('لیست تماشا در دستگاه‌های مختلف', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
      const SizedBox(height: 8),
      const Text('با حساب کاربری خود، عنوان‌های ذخیره‌شده را ادغام کنید. رمز عبور، فایل دانلود و تنظیمات دستگاه منتقل نمی‌شوند.', textAlign: TextAlign.center),
      const SizedBox(height: 20),
      Card(child: ListTile(leading: const Icon(Icons.bookmarks_outlined), title: const Text('عنوان‌های ذخیره‌شده در دستگاه'), trailing: Text((_prefs.getStringList('filmcase_saved_titles') ?? []).length.toString()))),
      if (_remoteCount != null) Card(child: ListTile(leading: const Icon(Icons.cloud_done_outlined), title: const Text('عنوان‌های سرور'), trailing: Text(_remoteCount.toString()))),
      const SizedBox(height: 16),
      ElevatedButton.icon(onPressed: _busy ? null : () => _sync(upload: true), icon: const Icon(Icons.sync), label: const Text('ادغام و همگام‌سازی با سرور')),
      OutlinedButton.icon(onPressed: _busy ? null : () => _sync(upload: false), icon: const Icon(Icons.cloud_download_outlined), label: const Text('دریافت از سرور')),
      if (_busy) const LinearProgressIndicator(),
      if (_message != null) Padding(padding: const EdgeInsets.all(12), child: Text(_message!, textAlign: TextAlign.center)),
    ]),
  );
}
