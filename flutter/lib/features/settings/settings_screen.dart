import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تنظیمات')),
      body: ListView(
        children: const [
          ListTile(title: Text('کیفیت پیش‌فرض'), subtitle: Text('AUTO')),
          ListTile(title: Text('دانلود فقط با Wi-Fi'), subtitle: Text('خاموش')),
          ListTile(title: Text('اعلان قسمت‌های جدید'), subtitle: Text('روشن')),
        ],
      ),
    );
  }
}
