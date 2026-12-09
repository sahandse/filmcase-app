import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';

import '../../core/notifications/new_episodes_notifier.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notifications = true;
  bool _loading = true;
  bool _wifiOnly = false;
  String _quality = 'ask';
  static const qualities = {'ask': 'انتخاب هنگام پخش', '480': '480p', '720': '720p', '1080': '1080p', '2160': '4K'};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final v = await NewEpisodesNotifier.isEnabled();
    final prefs = await SharedPreferences.getInstance();
    final quality = prefs.getString('filmcase_default_quality') ?? 'ask';
    if (mounted) setState(() { _notifications = v; _wifiOnly = prefs.getBool('filmcase_wifi_only') ?? false; _quality = qualities.containsKey(quality) ? quality : 'ask'; _loading = false; });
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
          const Padding(padding: EdgeInsets.fromLTRB(16, 20, 16, 8), child: Text('پخش و دانلود', style: TextStyle(fontWeight: FontWeight.bold))),
          ListTile(
            leading: const Icon(Icons.high_quality_outlined),
            title: const Text('کیفیت پیش‌فرض پخش'),
            subtitle: const Text('در صورت نبود کیفیت انتخابی، فهرست کیفیت‌ها نمایش داده می‌شود.'),
            trailing: DropdownButton<String>(value: _quality, items: qualities.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(), onChanged: _loading ? null : (value) async {
              if (value == null) return;
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('filmcase_default_quality', value);
              if (mounted) setState(() => _quality = value);
            }),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.wifi),
            title: const Text('دانلود فقط با Wi-Fi'),
            subtitle: const Text('برای دانلودهای جدید؛ دانلودهای قبلی تنظیم خود را حفظ می‌کنند.'),
            value: _wifiOnly,
            onChanged: _loading ? null : (value) async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('filmcase_wifi_only', value);
              if (mounted) setState(() => _wifiOnly = value);
            },
          ),
          const Divider(),
          const Padding(padding: EdgeInsets.fromLTRB(16, 20, 16, 8), child: Text('اعلان‌ها', style: TextStyle(fontWeight: FontWeight.bold))),
          SwitchListTile(
            title: const Text('اعلان قسمت‌های جدید'),
            subtitle: Text(_notifications ? 'روشن' : 'خاموش'),
            value: _notifications,
            onChanged: _loading ? null : _toggle,
          ),
          const Divider(),
          ListTile(leading: const Icon(Icons.history), title: const Text('تاریخچه تماشا'), onTap: () => context.push('/history')),
          ListTile(leading: const Icon(Icons.download_outlined), title: const Text('مدیریت دانلودها'), onTap: () => context.go('/downloads')),
        ],
      ),
    );
  }
}