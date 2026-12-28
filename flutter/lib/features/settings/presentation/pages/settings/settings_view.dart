import 'package:filmcase/core/api/api_constants.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/core/ui/filmcase_ui.dart';
import 'package:filmcase/features/settings/release_links.dart';
import 'package:filmcase/features/settings/support_dialogs.dart';
import 'package:filmcase/features/tv/tv_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import 'controller/cubit/settings_cubit.dart';
import 'controller/cubit/settings_state.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  @override
  void initState() {
    super.initState();
    if (!TvDevice.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadConfig());
    }
  }

  Future<void> _loadConfig() async {
    final cubit = context.read<SettingsCubit>();
    if (cubit.state.configLoading) return;
    try {
      await cubit.loadConfig();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('دریافت تنظیمات سایت ناموفق بود')));
      }
    }
  }

  Widget _link(String title, IconData icon, String? url) => ListTile(
        leading: Icon(icon),
        title: Text(title),
        enabled: validReleaseLink(url) != null,
        subtitle: validReleaseLink(url) == null ? const Text('هنوز در پنل تعریف نشده') : null,
        trailing: const Icon(Icons.open_in_new, size: 18),
        onTap: () => openReleaseLink(context, url),
      );

  Future<void> _checkUpdate() async {
    await _loadConfig();
    if (!mounted) return;
    final config = context.read<SettingsCubit>().state.config;
    if (config == null) return;
    if (config.latestVersion != null && appVersionIsOlder(ApiConstants.appVersion, config.latestVersion!)) {
      await openReleaseLink(context, config.updateUrl ?? config.apkUrl);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(config.latestVersion == null ? 'نسخه جدید در پاسخ سایت مشخص نشده است' : 'نسخه فعلی به‌روز است'),
      ));
    }
  }

  Future<void> _toggle(bool value) async {
    if (value) {
      final status = await Permission.notification.request();
      if (!status.isGranted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اجازه اعلان داده نشد')));
        }
        return;
      }
    }
    await context.read<SettingsCubit>().toggleNotifications(value);
  }

  Widget _heading(String label) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 20, 2, 10),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      );

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) {
        final cubit = context.read<SettingsCubit>();
        final tv = TvDevice.active;
        const accent = AppColors.primary;
        return Scaffold(
          appBar: AppBar(title: const Text('تنظیمات')),
          body: state.loading
              ? const FilmcaseLoading()
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _heading(tv ? 'پخش' : 'پخش و دانلود'),
                    Card(
                      child: Column(
                        children: [
                          ListTile(
                            leading: Icon(Icons.high_quality_outlined, color: accent),
                            title: const Text('کیفیت پیش‌فرض پخش'),
                            subtitle: Text(SettingsState.qualities[state.quality] ?? SettingsState.qualities['ask']!),
                            trailing: const Icon(Icons.chevron_left),
                            onTap: () async {
                              final value = await showDialog<String>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('کیفیت پخش'),
                                  scrollable: true,
                                  content: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      for (final option in SettingsState.qualities.entries)
                                        ListTile(
                                          title: Text(option.value),
                                          trailing: option.key == state.quality ? Icon(Icons.check_circle, color: accent) : null,
                                          onTap: () => Navigator.pop(ctx, option.key),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                              if (value == null || !mounted) return;
                              await cubit.setQuality(value);
                            },
                          ),
                          if (!tv) ...[
                            const Divider(),
                            SwitchListTile(
                              secondary: Icon(Icons.wifi, color: accent),
                              title: const Text('دانلود فقط با Wi-Fi'),
                              subtitle: const Text('برای دانلودهای جدید'),
                              value: state.wifiOnly,
                              onChanged: (value) async {
                                await cubit.setWifiOnly(value);
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    _heading('اعلان‌ها'),
                    Card(
                      child: SwitchListTile(
                        secondary: Icon(Icons.notifications_outlined, color: accent),
                        title: const Text('اعلان قسمت‌های جدید'),
                        subtitle: Text(state.notifications ? 'روشن' : 'خاموش'),
                        value: state.notifications,
                        onChanged: _toggle,
                      ),
                    ),
                    _heading('حریم خصوصی و کتابخانه'),
                    Card(
                      child: Column(
                        children: [
                          ListTile(
                            leading: Icon(Icons.family_restroom, color: accent),
                            title: const Text('کنترل والدین'),
                            trailing: const Icon(Icons.chevron_left),
                            onTap: () => context.push('/family'),
                          ),
                          const Divider(),
                          ListTile(
                            leading: Icon(Icons.history, color: accent),
                            title: const Text('تاریخچه تماشا'),
                            trailing: const Icon(Icons.chevron_left),
                            onTap: () => context.push('/history'),
                          ),
                          const Divider(),
                          ListTile(
                            leading: Icon(Icons.bookmark_outline, color: accent),
                            title: const Text('لیست تماشا'),
                            trailing: const Icon(Icons.chevron_left),
                            onTap: () => context.push('/watchlist'),
                          ),
                          const Divider(),
                          ListTile(
                            leading: Icon(Icons.video_library_outlined, color: accent),
                            title: const Text('کتابخانه شخصی'),
                            trailing: const Icon(Icons.chevron_left),
                            onTap: () => context.push('/library'),
                          ),
                          const Divider(),
                          ListTile(
                            leading: Icon(Icons.person_outline_rounded, color: accent),
                            title: const Text('حساب کاربری'),
                            trailing: const Icon(Icons.chevron_left),
                            onTap: () => context.push('/profile'),
                          ),
                          if (!tv) ...[
                            const Divider(),
                            ListTile(
                              leading: Icon(Icons.download_outlined, color: accent),
                              title: const Text('مدیریت دانلودها'),
                              trailing: const Icon(Icons.chevron_left),
                              onTap: () => context.go('/downloads'),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (!tv) ...[
                      _heading('پشتیبانی و درباره برنامه'),
                      Card(
                        child: Column(
                          children: [
                            ListTile(
                              leading: const Icon(Icons.update),
                              title: const Text('بررسی به‌روزرسانی'),
                              subtitle: Text('نسخه ${ApiConstants.appVersion}'),
                              onTap: state.configLoading ? null : _checkUpdate,
                            ),
                            ListTile(
                              leading: const Icon(Icons.support_agent),
                              title: const Text('پشتیبانی و تیکت'),
                              subtitle: const Text('ارسال پیام و پیگیری پاسخ'),
                              trailing: const Icon(Icons.chevron_left),
                              onTap: () => context.push('/support'),
                            ),
                            if (validReleaseLink(state.config?.supportUrl) != null)
                              _link('صفحه پشتیبانی در سایت', Icons.open_in_new, state.config?.supportUrl),
                            ListTile(
                              leading: const Icon(Icons.movie_filter_outlined, color: accent),
                              title: const Text('درخواست فیلم و سریال'),
                              subtitle: const Text('به ما بگویید چه عنوانی اضافه شود'),
                              trailing: const Icon(Icons.chevron_left),
                              onTap: () => context.push('/request-title'),
                            ),
                            ListTile(
                              leading: const Icon(Icons.groups_outlined, color: accent),
                              title: const Text('بازیگران و هنرمندان'),
                              subtitle: const Text('فهرست بازیگران و آثارشان'),
                              trailing: const Icon(Icons.chevron_left),
                              onTap: () => context.push('/actors'),
                            ),
                            if (validReleaseLink(state.config?.requestUrl) != null)
                              _link('درخواست در سایت', Icons.open_in_new, state.config?.requestUrl),
                            _link('گزارش مشکل', Icons.report_outlined, state.config?.reportUrl),
                            _link('حریم خصوصی', Icons.privacy_tip_outlined, state.config?.privacyUrl),
                            if (validReleaseLink(state.config?.termsUrl) != null)
                              _link('قوانین استفاده', Icons.description_outlined, state.config?.termsUrl)
                            else
                              ListTile(
                                leading: const Icon(Icons.description_outlined),
                                title: const Text('قوانین استفاده'),
                                trailing: const Icon(Icons.chevron_left),
                                onTap: () => showUsageTerms(context),
                              ),
                            _link('حذف حساب کاربری', Icons.person_remove_outlined, state.config?.deleteAccountUrl),
                            ListTile(
                              leading: const Icon(Icons.language),
                              title: const Text('وب‌سایت فیلم کیس'),
                              onTap: () => openReleaseLink(context, ApiConstants.baseHost),
                            ),
                            ListTile(
                              leading: const Icon(Icons.help_outline),
                              title: const Text('راهنما و پرسش‌های متداول'),
                              trailing: const Icon(Icons.chevron_left),
                              onTap: () => showHelpFaq(context),
                            ),
                            ListTile(
                              leading: const Icon(Icons.download_outlined),
                              title: const Text('دانلود برنامه تندرو'),
                              subtitle: const Text('برای دانلود سریع‌تر و پخش با تندرو'),
                              trailing: const Icon(Icons.open_in_new, size: 18),
                              onTap: () => openReleaseLink(context, 'https://cafebazaar.ir/app/?id=ir.tondro.app'),
                            ),
                            if (validReleaseLink(state.config?.bazaarUrl) != null)
                              _link('به‌روزرسانی از بازار', Icons.shop_outlined, state.config?.bazaarUrl),
                            if (validReleaseLink(state.config?.myketUrl) != null)
                              _link('به‌روزرسانی از مایکت', Icons.shop_outlined, state.config?.myketUrl),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 30),
                    Center(child: Image.asset('assets/images/filmcase_logo.png', width: 40, height: 40, fit: BoxFit.contain)),
                    const SizedBox(height: 8),
                    const Text('فیلم کیس', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
                    const SizedBox(height: 24),
                  ],
                ),
        );
      },
    );
  }
}
