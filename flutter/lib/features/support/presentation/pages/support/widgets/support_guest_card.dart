import 'package:filmcase/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// کارت دعوت مهمان به ارسال تیکت یا ورود به حساب.
class SupportGuestCard extends StatelessWidget {
  const SupportGuestCard({super.key, required this.onNewTicket, required this.onLogin});

  final VoidCallback onNewTicket;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('تیکت جدید', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text(
            'سوال یا مشکل خود را برای پشتیبانی بفرستید. برای دیدن پاسخ‌ها و پیگیری تیکت‌ها وارد حساب شوید.',
            style: TextStyle(color: AppColors.muted, height: 1.8),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: onNewTicket,
                icon: const Icon(Icons.support_agent),
                label: const Text('ارسال پیام به پشتیبانی'),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          TextButton(onPressed: onLogin, child: const Text('ورود به حساب')),
        ]),
      ),
    );
  }
}
