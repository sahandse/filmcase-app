import 'package:filmcase/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// نوار اطلاع‌رسانی همگام بودن لیست با حساب کاربری.
class WatchlistSyncBanner extends StatelessWidget {
  const WatchlistSyncBanner({super.key, required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(children: [
        const Icon(Icons.cloud_done_outlined, size: 16, color: AppColors.primary),
        const SizedBox(width: 6),
        const Expanded(
          child: Text(
            'این لیست با حساب شما همگام است.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ),
        TextButton.icon(
          onPressed: onRefresh,
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('بروزرسانی'),
        ),
      ]),
    );
  }
}
