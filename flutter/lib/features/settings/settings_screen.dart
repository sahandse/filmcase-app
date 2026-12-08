import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/notifications/new_episodes_notifier.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notifications = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final v = await NewEpisodesNotifier.isEnabled();
    if (mounted) setState(() { _notifications = v; _loading = false; });
  }

  Future<void> _toggle(bool value) async {
    if (value) {
      final status = await Permission.notification.request();
      if (!status.isGranted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('اجازه اعلان داده نشد')),
          );
        }
        return;
      }
    }
    await NewEpisodesNotifier.setEnabled(value);
    if (mounted) setState(() => _notifications = value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تنظیمات')),
      body: ListView(
        children: [
          ListTile(title: const Text('کیفیت پیش‌فرض'), subtitle: const Text('AUTO')),
          ListTile(title: const Text('دانلود فقط با Wi-Fi'), subtitle: const Text('خاموش')),
          SwitchListTile(
            title: const Text('اعلان قسمت‌های جدید'),
            subtitle: Text(_notifications ? 'روشن' : 'خاموش'),
            value: _notifications,
            onChanged: _loading ? null : _toggle,
          ),
        ],
      ),
    );
  }
}