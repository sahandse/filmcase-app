import 'package:flutter/material.dart';

/// سربرگ توضیحی صفحه همگام‌سازی.
class SyncIntro extends StatelessWidget {
  const SyncIntro({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(children: [
      Icon(Icons.cloud_sync_outlined, size: 64),
      SizedBox(height: 16),
      Text(
        'لیست تماشا در دستگاه‌های مختلف',
        textAlign: TextAlign.center,
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
      ),
      SizedBox(height: 8),
      Text(
        'با حساب کاربری خود، عنوان‌های ذخیره‌شده را ادغام کنید. رمز عبور، فایل دانلود و تنظیمات دستگاه منتقل نمی‌شوند.',
        textAlign: TextAlign.center,
      ),
      SizedBox(height: 20),
    ]);
  }
}
