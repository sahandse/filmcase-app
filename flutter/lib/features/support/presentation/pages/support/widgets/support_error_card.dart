import 'package:flutter/material.dart';

/// کارت نمایش خطا در فهرست تیکت‌ها.
class SupportErrorCard extends StatelessWidget {
  const SupportErrorCard({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.error_outline, color: Colors.redAccent),
        title: Text(message),
        trailing: TextButton(onPressed: onRetry, child: const Text('تلاش مجدد')),
      ),
    );
  }
}
