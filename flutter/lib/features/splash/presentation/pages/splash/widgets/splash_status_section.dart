import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/features/settings/release_links.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// بخش وضعیت صفحه شروع: نشانگر بارگذاری یا پیام خطا و دکمه‌ها.
class SplashStatusSection extends StatelessWidget {
  const SplashStatusSection({
    super.key,
    required this.error,
    required this.updateRequired,
    required this.updateUrl,
    required this.onRetry,
  });

  final String? error;
  final bool updateRequired;
  final String? updateUrl;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (error == null) {
      return const Column(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.5)),
        SizedBox(height: 12),
        Text('در حال دریافت اطلاعات...', style: TextStyle(fontSize: 12, color: AppColors.muted)),
      ]);
    }
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(error!, textAlign: TextAlign.center),
      const SizedBox(height: 12),
      if (validReleaseLink(updateUrl) != null)
        ElevatedButton(
          onPressed: () => openReleaseLink(context, updateUrl),
          child: const Text('دریافت به‌روزرسانی'),
        ),
      ElevatedButton(onPressed: onRetry, child: const Text('تلاش مجدد')),
      if (!updateRequired)
        TextButton(onPressed: () => context.go('/home'), child: const Text('ادامه')),
    ]);
  }
}
