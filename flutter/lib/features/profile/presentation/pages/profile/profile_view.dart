import 'dart:ui';

import 'package:filmcase/core/models/download_models.dart';
import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/core/ui/filmcase_ui.dart';
import 'package:filmcase/features/tv/tv_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'controller/cubit/profile_cubit.dart';
import 'controller/cubit/profile_state.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  Future<void> _editName(BuildContext context, ProfileCubit cubit) async {
    final controller = TextEditingController(text: cubit.state.name ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ویرایش نام'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(labelText: 'نام نمایشی'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('ذخیره')),
        ],
      ),
    );
    if (result == null || result.trim().isEmpty) return;
    try {
      await cubit.editName(result.trim());
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نام ذخیره شد')));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
    }
  }

  Future<void> _pickBirthdate(BuildContext context, ProfileCubit cubit) async {
    final now = DateTime.now();
    final current = DateTime.tryParse(cubit.state.birthdate ?? '') ?? DateTime(now.year - 20, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(1901),
      lastDate: DateTime(now.year - 1, now.month, now.day),
      helpText: 'تاریخ تولد',
    );
    if (picked == null) return;
    final iso = '${picked.year.toString().padLeft(4, '0')}-'
        '${picked.month.toString().padLeft(2, '0')}-'
        '${picked.day.toString().padLeft(2, '0')}';
    try {
      await cubit.saveBirthdate(iso);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تاریخ تولد ذخیره شد')));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
    }
  }

  Future<void> _logout(BuildContext context, ProfileCubit cubit) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('خروج از حساب؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('انصراف')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('خروج')),
        ],
      ),
    );
    if (confirm != true) return;
    await cubit.logout();
  }

  String _birthLabel(ProfileState state) {
    final birthdate = state.birthdate;
    if (birthdate == null || birthdate.isEmpty) return 'ثبت نشده';
    final date = DateTime.tryParse(birthdate);
    if (date == null) return birthdate;
    final now = DateTime.now();
    int age = now.year - date.year;
    if (now.month < date.month || (now.month == date.month && now.day < date.day)) age--;
    return '$age سال · $birthdate';
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        final cubit = context.read<ProfileCubit>();
        final screen = Scaffold(
          appBar: TvDevice.active ? null : AppBar(title: const Text('پروفایل')),
          body: state.loading
              ? const FilmcaseLoading()
              : RefreshIndicator(
                  onRefresh: cubit.load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      _headerCard(context, cubit, state),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(child: _stat(context, cubit, Icons.bookmark_outline, 'لیست تماشا', state.savedCount, '/watchlist')),
                          if (!TvDevice.active) ...[
                            const SizedBox(width: 10),
                            Expanded(child: _stat(context, cubit, Icons.download_done, 'دانلود کامل', state.downloadCount, '/downloads')),
                          ],
                        ],
                      ),
                      const SizedBox(height: 24),
                      if (state.loggedIn && !TvDevice.active) ...[
                        Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(14),
                            leading: const Icon(Icons.tv, color: AppColors.primary, size: 32),
                            title: const Text('ورود آسان به وب و تلویزیون', style: TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: const Text('اسکن QR یا ورود کد شش‌رقمی'),
                            trailing: const Icon(Icons.chevron_left),
                            onTap: () => context.push('/device-link'),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                      const Padding(padding: EdgeInsets.only(bottom: 10), child: Text('کتابخانه و حساب', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                      Card(
                        child: Column(
                          children: [
                            _menu(context, cubit, Icons.calendar_month, 'تقویم انتشار سریال‌ها', '/calendar'),
                            _menu(context, cubit, Icons.update, 'مرکز بروزرسانی محتوا', '/updates'),
                            _menu(context, cubit, Icons.video_library_outlined, 'کتابخانه شخصی', '/library'),
                            _menu(context, cubit, Icons.history, 'تاریخچه و ادامه تماشا', '/history'),
                            _menu(context, cubit, Icons.sync, 'همگام‌سازی بین دستگاه‌ها', '/sync'),
                            const Divider(),
                            _menu(context, cubit, Icons.bookmark_outline, 'لیست تماشا', '/watchlist'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Padding(padding: EdgeInsets.only(bottom: 10), child: Text('تنظیمات و خانواده', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                      Card(
                        child: Column(
                          children: [
                            _menu(context, cubit, Icons.settings_outlined, 'تنظیمات', '/settings'),
                            const Divider(),
                            _menu(context, cubit, Icons.family_restroom, 'کنترل والدین', '/family'),
                          ],
                        ),
                      ),
                      if (state.loggedIn) ...[
                        const SizedBox(height: 24),
                        OutlinedButton.icon(
                          onPressed: () => _logout(context, cubit),
                          icon: const Icon(Icons.logout, color: Colors.redAccent),
                          label: const Text('خروج از حساب'),
                        ),
                      ],
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
        );
        return screen;
      },
    );
  }

  Widget _headerCard(BuildContext context, ProfileCubit cubit, ProfileState state) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: AppColors.softPrimary,
                child: Text(
                  (state.name?.isNotEmpty == true ? state.name![0] : 'ک').toUpperCase(),
                  style: const TextStyle(color: AppColors.primary, fontSize: 26, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.loggedIn ? (state.name ?? 'کاربر فیلم کیس') : 'کاربر مهمان',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      state.loggedIn ? (state.email ?? 'حساب کاربری') : 'برای همگام‌سازی وارد حساب شوید',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                    if (state.loggedIn) ...[
                      const SizedBox(height: 8),
                      Text('تاریخ تولد: ${_birthLabel(state)}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    ],
                  ],
                ),
              ),
              if (state.loggedIn)
                IconButton(
                  tooltip: 'ویرایش نام',
                  onPressed: () => _editName(context, cubit),
                  icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
                ),
            ],
          ),
          if (!state.loggedIn) ...[
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: () async {
                await context.push('/auth');
                if (context.mounted) await cubit.load();
              },
              icon: const Icon(Icons.login),
              label: const Text('ورود / ثبت‌نام'),
            ),
          ],
          if (state.loggedIn) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickBirthdate(context, cubit),
                    icon: const Icon(Icons.cake_outlined, size: 18),
                    label: Text(state.birthdate == null ? 'ثبت تاریخ تولد' : 'ویرایش تاریخ تولد', style: const TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await context.push('/sync');
                      if (context.mounted) await cubit.load();
                    },
                    icon: const Icon(Icons.cloud_sync_outlined, size: 18),
                    label: const Text('همگام‌سازی', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _stat(BuildContext context, ProfileCubit cubit, IconData icon, String label, int value, String route) => Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () async {
            await context.push(route);
            if (context.mounted) await cubit.load();
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Icon(icon, color: TvDevice.active ? Colors.white : AppColors.primary),
                const SizedBox(height: 6),
                Text(value.toString(), style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
                Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
        ),
      );

  Widget _menu(BuildContext context, ProfileCubit cubit, IconData icon, String title, String route) {
    Future<void> open() async {
      await context.push(route);
      if (context.mounted) await cubit.load();
    }

    final tile = ListTile(
      leading: Icon(icon, color: TvDevice.active ? Colors.white70 : AppColors.primary),
      title: Text(title),
      trailing: const Icon(Icons.chevron_left, color: AppColors.muted),
      onTap: TvDevice.active ? null : open,
    );
    return TvDevice.active ? TvFocusTile(onPressed: open, child: tile) : tile;
  }
}
