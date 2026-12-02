import 'package:flutter/material.dart';
import '../theme/theme_settings.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('پروفایل و تنظیمات')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      const Card(child: ListTile(leading: CircleAvatar(child: Icon(Icons.person_outline)),
        title: Text('کاربر مهمان'), subtitle: Text('فیلم کیس • محتوای رایگان و خرید تک‌فیلم'))),
      const SizedBox(height: 24),
      Text('ظاهر برنامه', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 12),
      ValueListenableBuilder<ThemeMode>(valueListenable: ThemeSettings.instance,
        builder: (context, mode, _) => Wrap(spacing: 8, runSpacing: 8,
          children: ThemeMode.values.map((option) => ChoiceChip(
            label: Text(switch (option) { ThemeMode.dark => 'تاریک', ThemeMode.light => 'روشن', ThemeMode.system => 'سیستم' }),
            selected: mode == option,
            onSelected: (_) async {
              try { await ThemeSettings.instance.setMode(option); }
              catch (_) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ذخیره تنظیمات انجام نشد.'))); }
            },
          )).toList())),
      const SizedBox(height: 24),
      Card(child: ListTile(leading: const Icon(Icons.info_outline), title: const Text('درباره فیلم کیس'),
        onTap: () => showAboutDialog(context: context, applicationName: 'Filmcase | فیلم کیس',
          children: const [Text('پلتفرم فارسی فیلم و سریال؛ وب، اندروید و تلویزیون با اطلاعات مشترک سرور.\nتوسعه: Sahand Rezvan')]))),
    ]),
  );
}
