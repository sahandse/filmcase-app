import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/di/service_locator.dart';
import '../../core/storage/auth_storage.dart';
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
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('کاربر: ${_name ?? (_loggedIn ? 'کاربر' : 'مهمان')}'),
            if (_email != null) ...[
              const SizedBox(height: 8),
              Text('ایمیل: $_email'),
            ],
            const SizedBox(height: 24),
            if (_loggedIn)
              ElevatedButton(onPressed: _logout, child: const Text('خروج'))
            else
              ElevatedButton(
                onPressed: () => context.go('/auth'),
                child: const Text('ورود / ثبت‌نام'),
              ),
          ],
        ),
      ),
    );
  }
}
