import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/di/service_locator.dart';
import '../../core/storage/auth_storage.dart';
import '../../core/theme/app_theme.dart';
import '../auth/auth_repository.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _name;
  String? _email;
  bool _loggedIn = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final storage = sl<AuthStorage>();
    final token = await storage.readToken();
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
      _loggedIn = token != null && token.isNotEmpty;
      _name = (name != null && name.isNotEmpty) ? name : null;
      _email = (email != null && email.isNotEmpty) ? email : null;
    });
  }

  Future<void> _logout() async {
    await sl<AuthRepository>().logout();
    if (!mounted) return;
    context.go('/auth');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('پروفایل')),
      body: ListView(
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
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            leading: const Icon(Icons.bookmark_outline, size: 22),
            title: const Text('لیست تماشا', style: TextStyle(fontSize: 14)),
            trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.muted),
            onTap: () => context.push('/watchlist'),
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
          const SizedBox(height: 24),
          if (_loggedIn)
            OutlinedButton(onPressed: _logout, child: const Text('خروج از حساب'))
          else
            ElevatedButton(
              onPressed: () => context.go('/auth'),
              child: const Text('ورود / ثبت‌نام'),
            ),
        ],
      ),
    );
  }
}
