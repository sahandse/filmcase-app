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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final storage = sl<AuthStorage>();
    setState(() {
      _name = storage.readUserJson();
      _email = null;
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
            Text('کاربر: ${_name ?? '-'}'),
            const SizedBox(height: 24),
            ElevatedButton(onPressed: _logout, child: const Text('خروج')),
          ],
        ),
      ),
    );
  }
}
