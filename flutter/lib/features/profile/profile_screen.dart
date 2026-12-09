import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../downloads/download_repository.dart';
import '../../core/models/download_models.dart';

import '../../core/di/service_locator.dart';
import '../../core/storage/auth_storage.dart';
import '../../core/theme/app_theme.dart';
import '../auth/auth_repository.dart';
import '../tv/tv_catalog.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _name;
  String? _email;
  bool _loggedIn = false;
  bool _loading = true;
  int _savedCount = 0;
  int _downloadCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final storage = sl<AuthStorage>();
    final repo = sl<AuthRepository>();
    if (await repo.isLoggedIn()) await repo.me();
    final token = await storage.readToken();
    final prefs = sl<SharedPreferences>();
    final downloads = sl<DownloadRepository>();
    await downloads.loadPersistedAndSync();
    final raw = storage.readUserJson();
    String? name;
    String? email;
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          name = decoded['name']?.toString();
          email = decoded['email']?.toString();
        }
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _savedCount = (prefs.getStringList('filmcase_saved_titles') ?? []).length;
      _downloadCount = downloads.current.where((e) => e.status == DownloadStatus.completed).length;
      _loggedIn = token != null && token.isNotEmpty;
      _name = (name != null && name.isNotEmpty) ? name : null;
      _email = (email != null && email.isNotEmpty) ? email : null;
    });
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(context: context, builder: (context) => AlertDialog(title: const Text('خروج از حساب؟'), actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('انصراف')), TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('خروج'))]));
    if (confirm != true) return;
    await sl<AuthRepository>().logout();
    if (!mounted) return;
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('پروفایل')),
      body: _loading ? const Center(child: CircularProgressIndicator()) : RefreshIndicator(onRefresh: _load, child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border, width: 0.8),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.background,
                  child: Icon(Icons.person_outline, color: AppColors.onSurface),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _name ?? (_loggedIn ? 'کاربر' : 'کاربر مهمان'),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      if (_email != null) ...[
                        const SizedBox(height: 2),
                        Text(_email!, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: Card(child: ListTile(leading: const Icon(Icons.bookmark_outline), title: Text('$_savedCount'), subtitle: const Text('لیست تماشا'), onTap: () async { await context.push('/watchlist'); if (mounted) await _load(); }))),
            Expanded(child: Card(child: ListTile(leading: const Icon(Icons.download_outlined), title: Text('$_downloadCount'), subtitle: const Text('دانلود کامل'), onTap: () async { await context.push('/downloads'); if (mounted) await _load(); }))),
          ]),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            leading: const Icon(Icons.bookmark_outline, size: 22),
            title: const Text('لیست تماشا', style: TextStyle(fontSize: 14)),
            trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.muted),
            onTap: () async { await context.push('/watchlist'); if (mounted) await _load(); },
          ),
          const Divider(),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            leading: const Icon(Icons.settings_outlined, size: 22),
            title: const Text('تنظیمات', style: TextStyle(fontSize: 14)),
            trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.muted),
            onTap: () => context.push('/settings'),
          ),
          const Divider(),
          ListTile(leading: const Icon(Icons.history), title: const Text('تاریخچه و ادامه تماشا'), onTap: () => context.push('/history')),
          ListTile(leading: const Icon(Icons.sync), title: const Text('همگام‌سازی لیست تماشا'), onTap: () async { await context.push('/sync'); if (mounted) await _load(); }),
          ListTile(leading: const Icon(Icons.family_restroom), title: const Text('کنترل والدین'), onTap: () => context.push('/family')),
          if (_loggedIn && !TvDevice.active) ListTile(leading: const Icon(Icons.tv), title: const Text('اتصال به تلویزیون'), onTap: () => context.push('/device-link')),
          const SizedBox(height: 24),
          if (_loggedIn)
            OutlinedButton(onPressed: _logout, child: const Text('خروج از حساب'))
          else
            ElevatedButton(
              onPressed: () async { await context.push('/auth'); if (mounted) await _load(); },
              child: const Text('ورود / ثبت‌نام'),
            ),
        ],
      )),
    );
  }
}
