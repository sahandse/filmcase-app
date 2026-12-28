import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_constants.dart';
import '../../core/di/injection_container.dart';
import '../../core/models/filmcase_models.dart';

Future<AppConfig> loadReleaseConfig() async {
  final response = await sl<ApiClient>().getRaw(ApiConstants.endpointAppConfig);
  if (!response.isSuccessful) throw StateError('Config unavailable');
  final decoded = jsonDecode(response.rawBody);
  if (decoded is! Map) throw const FormatException('Config');
  final data = decoded['data'] is Map ? decoded['data'] as Map : decoded;
  return AppConfig.fromJson(Map<String, dynamic>.from(data));
}

Uri? validReleaseLink(String? raw) {
  final uri = Uri.tryParse(raw?.trim() ?? '');
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty && uri.userInfo.isEmpty ? uri : null;
}

Future<void> openReleaseLink(BuildContext context, String? raw) async {
  final uri = validReleaseLink(raw);
  try {
    if (uri != null && await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
  } catch (_) {}
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('این پیوند در دسترس نیست یا هنوز در پنل تنظیم نشده است.')));
  }
}

/// Sends the problem report to the backend. Returns false when offline or not sent.
Future<bool> sendProblemReport({String? slug, required String message}) async {
  if (slug == null || slug.trim().isEmpty) return false;
  try {
    final resp = await sl<ApiClient>().postRaw('/reports', body: {'slug': slug.trim(), 'message': message.trim()});
    return resp.isSuccessful;
  } catch (_) {
    return false;
  }
}

Future<void> showPlaybackReport(BuildContext context, String? title, String? slug) async {
  final message = ['گزارش مشکل پخش فیلم کیس', if (title != null) title, if (slug != null) 'شناسه: $slug', 'نسخه: ${ApiConstants.appVersion}'].join('\n');
  final controller = TextEditingController();
  final choice = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('گزارش مشکل'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${title ?? ''}\nمشکل را کوتاه توضیح دهید (اختیاری):', style: const TextStyle(height: 1.7)),
        const SizedBox(height: 10),
        TextField(controller: controller, maxLines: 3, decoration: const InputDecoration(hintText: 'مثلاً صدا ندارد یا پخش قطع می‌شود')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
        FilledButton(onPressed: () => Navigator.pop(ctx, 'send'), child: const Text('ارسال گزارش')),
      ],
    ),
  );
  final note = controller.text.trim();
  controller.dispose();
  if (choice != 'send' || !context.mounted) return;
  final body = note.isEmpty ? message : '$message\nتوضیح: $note';
  final sent = await sendProblemReport(slug: slug, message: body);
  if (!context.mounted) return;
  if (sent) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('گزارش شما ثبت شد. پشتیبانی بررسی می‌کند.')));
    return;
  }
  await Clipboard.setData(ClipboardData(text: body));
  if (!context.mounted) return;
  String? target;
  try {
    final config = await loadReleaseConfig();
    target = config.reportUrl ?? config.supportUrl;
  } catch (_) {}
  if (!context.mounted) return;
  if (validReleaseLink(target) != null) {
    await openReleaseLink(context, target);
    return;
  }
  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ارسال آنلاین ناموفق بود؛ متن گزارش کپی شد. از بخش پشتیبانی و تیکت آن را بفرستید.')));
}
