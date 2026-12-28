import 'package:filmcase/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// پیام ورود حساب برای کاربری که وارد نشده است.
class DeviceLinkLoginPrompt extends StatelessWidget {
  const DeviceLinkLoginPrompt({
    super.key,
    required this.message,
    required this.onLogin,
  });

  final String? message;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text(
        'ابتدا در همین برنامه وارد حساب خود شوید.',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.muted),
      ),
      const SizedBox(height: 14),
      FilledButton.icon(
        onPressed: onLogin,
        icon: const Icon(Icons.login),
        label: const Text('ورود / ثبت‌نام'),
      ),
      if (message != null)
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(message!, textAlign: TextAlign.center),
        ),
    ]);
  }
}
