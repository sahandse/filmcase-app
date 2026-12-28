import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import '../../core/api/api_constants.dart';
import '../../core/di/injection_container.dart';
import '../auth/auth_repository.dart';
import '../history/watch_history.dart';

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
  int? _progressCount;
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

  Future<void> _syncProgress({required bool upload}) async {
    if (_busy) return;
    final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('همگام‌سازی ادامه تماشا'),
      content: Text(upload ? 'موقعیت پخش عنوان‌های موجود در این دستگاه به حساب فعلی ارسال می‌شود. فقط در صورت استفاده از حساب شخصی خود تأیید کنید.' : 'موقعیت پخش از حساب فعلی دریافت می‌شود. موقعیت‌های موجود در دستگاه حفظ خواهند شد.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تأیید'))],
    ));
    if (!mounted || confirm != true || _busy) return;
    setState(() { _busy = true; _message = null; });
    try {
      final options = await _options();
      final response = await _dio.get<String>(ApiConstants.baseApiUrl + '/progress', options: options);
      final raw = jsonDecode(response.data ?? '');
      if (raw is! Map || raw['data'] is! List) throw Exception('ساختار پاسخ موقعیت پخش معتبر نیست.');
      final remote = <Map<String,dynamic>>[];
      for (final item in raw['data'] as List) {
        if (item is! Map) throw Exception('اطلاعات موقعیت پخش معتبر نیست.');
        final key = item['title_key']?.toString() ?? '';
        final url = item['stream_url']?.toString() ?? '';
        final pos = int.tryParse(item['position_ms'].toString());
        final dur = int.tryParse(item['duration_ms'].toString());
        if (key.isEmpty || pos == null || dur == null || dur <= 0 || pos < 0 || pos > dur) continue;
        remote.add({'title_key':key,'stream_url':url,'position_ms':pos,'duration_ms':dur});
      }
      final local = WatchHistory.read(_prefs);
      final items = <Map<String,dynamic>>[];
      for (final entry in local) {
        final key = entry['key']?.toString() ?? '';
        final url = entry['stream_url']?.toString() ?? '';
        final uri = Uri.tryParse(url);
        final pos = int.tryParse(entry['position'].toString());
        final dur = int.tryParse(entry['duration'].toString());
        // Do not upload signed URLs, credentials or local file paths.
        if (key.isEmpty || uri == null || uri.scheme != 'https' || uri.userInfo.isNotEmpty || uri.hasQuery || uri.hasFragment || pos == null || dur == null || dur <= 0 || pos < 0 || pos > dur) continue;
        items.add({'title_key':key,'stream_url':url,'position_ms':pos,'duration_ms':dur});
      }
      if (upload && items.isNotEmpty) {
        // Preserve remote-only entries and do not overwrite conflicts without a server timestamp contract.
        final remoteKeys = remote.map((e) => e['title_key']).toSet();
        final fresh = items.where((e) => !remoteKeys.contains(e['title_key'])).toList();
        if (fresh.isNotEmpty) {
          await _dio.post<String>(ApiConstants.baseApiUrl + '/progress/sync', data: {'items':[...remote,...fresh]}, options: options);
        }
      }
      var imported = 0;
      for (final item in remote) {
        final key = item['title_key'] as String;
        final prefKey = 'filmcase_position_' + base64Url.encode(utf8.encode(key));
        if (_prefs.containsKey(prefKey)) continue;
        final pos = item['position_ms'] as int;
        final dur = item['duration_ms'] as int;
        await _prefs.setInt(prefKey, pos >= dur - 5000 ? 0 : pos);
        imported++;
      }
      if (mounted) setState(() { _progressCount = remote.length; _message = 'موقعیت‌های جدید دریافت‌شده: $imported. موقعیت‌های قبلی بدون تغییر باقی ماندند.'; });
    } catch (_) {
      if (mounted) setState(() => _message = 'همگام‌سازی موقعیت پخش ناموفق بود. اتصال و API سرور را بررسی کنید.');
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
      const Divider(height: 32),
      const Text('ادامه تماشا', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
      if (_progressCount != null) Text('موقعیت‌های سرور: ' + _progressCount.toString()),
      OutlinedButton.icon(onPressed: _busy ? null : () => _syncProgress(upload: true), icon: const Icon(Icons.cloud_upload_outlined), label: const Text('ارسال موقعیت‌های جدید')),
      OutlinedButton.icon(onPressed: _busy ? null : () => _syncProgress(upload: false), icon: const Icon(Icons.cloud_download_outlined), label: const Text('دریافت موقعیت پخش')),
      if (_busy) const LinearProgressIndicator(),
      if (_message != null) Padding(padding: const EdgeInsets.all(12), child: Text(_message!, textAlign: TextAlign.center)),
    ]),
  );
}
