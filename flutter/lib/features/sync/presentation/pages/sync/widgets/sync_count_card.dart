import 'package:flutter/material.dart';

/// کارت نمایش تعداد عنوان‌های ذخیره‌شده در دستگاه یا سرور.
class SyncCountCard extends StatelessWidget {
  const SyncCountCard({
    super.key,
    required this.icon,
    required this.label,
    required this.count,
  });

  final IconData icon;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(label),
        trailing: Text(count.toString()),
      ),
    );
  }
}
