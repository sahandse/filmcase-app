import 'dart:convert';
import '../settings/release_links.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_constants.dart';
import '../../core/di/injection_container.dart';
import '../../core/theme/app_theme.dart';
import '../../core/models/filmcase_models.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String? _error;
  bool _updateRequired = false;
  String? _updateUrl;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    setState(() { _error = null; _updateRequired = false; _updateUrl=null; });
    try {
      final results = await Future.wait([
        sl<ApiClient>().getRaw(ApiConstants.endpointAppConfig),
        Future<void>.delayed(const Duration(milliseconds: 700)),
      ]);
      if (!mounted) return;
      final response = results.first as dynamic;
      if (response.isSuccessful != true) {
        throw Exception(response.errorMessage ?? 'خطا در دریافت تنظیمات');
      }
      final decoded = jsonDecode(response.rawBody as String);
      if (decoded is! Map) throw const FormatException('Invalid config');
      final config = decoded['data'] is Map ? decoded['data'] as Map : decoded;
      final parsed=AppConfig.fromJson(Map<String,dynamic>.from(config));
      final belowMinimum = parsed.minVersion != null &&
          parsed.minVersion!.trim().isNotEmpty &&
          appVersionIsOlder(ApiConstants.appVersion, parsed.minVersion!.trim());
      if (parsed.forceUpdate || belowMinimum) {
        final note = parsed.message?.trim().isNotEmpty == true
            ? parsed.message!
            : (parsed.latestVersion?.trim().isNotEmpty == true
                ? 'نسخه ${parsed.latestVersion} منتشر شده است. برنامه را به‌روزرسانی کنید.'
                : 'به‌روزرسانی برنامه لازم است');
        setState(() { _updateRequired = true; _error = note; _updateUrl=parsed.updateUrl??parsed.apkUrl; });
        return;
      }
      if (parsed.maintenance) {
        setState(() { _updateRequired = true; _error = parsed.message?.trim().isNotEmpty==true?parsed.message:'سامانه در حال به‌روزرسانی است'; });
        return;
      }
      context.go('/home');
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'خطا در دریافت تنظیمات اپلیکیشن');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 550),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) => Opacity(
                opacity: value, child: Transform.scale(scale: .88 + .12 * value, child: child)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 132, height: 132,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(gradient: RadialGradient(
                      colors: [AppColors.primary.withValues(alpha: .22), Colors.transparent])),
                    child: Image.asset('assets/images/filmcase_logo.png', width: 92, height: 92, fit: BoxFit.contain),
                  ),
                  const SizedBox(height: 18),
                  const Text('فیلم کیس', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  const Text('FilmCase', style: TextStyle(fontSize: 14, color: AppColors.primary)),
                  const SizedBox(height: 36),
                  if (_error == null) ...[
                    const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.5)),
                    const SizedBox(height: 12),
                    const Text('در حال دریافت اطلاعات...', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                  ] else ...[
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    if(validReleaseLink(_updateUrl)!=null)ElevatedButton(onPressed:()=>openReleaseLink(context,_updateUrl),child:const Text('دریافت به‌روزرسانی')),
                    ElevatedButton(onPressed: _bootstrap, child: const Text('تلاش مجدد')),
                    if (!_updateRequired)
                      TextButton(onPressed: () => context.go('/home'), child: const Text('ادامه')),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

