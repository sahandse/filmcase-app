import 'dart:convert';

import 'package:filmcase/core/api/api_constants.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/splash_result.dart';
import '../../domain/repository/splash_repository.dart';
import '../datasources/splash_remote_datasource.dart';

/// پیاده‌سازی بررسی تنظیمات اپلیکیشن (به‌روزرسانی اجباری و تعمیر).
@LazySingleton(as: SplashRepository)
class SplashRepositoryImpl implements SplashRepository {
  SplashRepositoryImpl(this._remote);

  final SplashRemoteDataSource _remote;

  @override
  Future<SplashResult> resolve() async {
    final results = await Future.wait([
      _remote.fetchAppConfigRaw(),
      Future<void>.delayed(const Duration(milliseconds: 700)),
    ]);
    final raw = results.first as String;
    final decoded = jsonDecode(raw);
    if (decoded is! Map) throw const FormatException('Invalid config');
    final config = decoded['data'] is Map ? decoded['data'] as Map : decoded;
    final parsed = AppConfig.fromJson(Map<String, dynamic>.from(config));
    final belowMinimum = parsed.minVersion != null &&
        parsed.minVersion!.trim().isNotEmpty &&
        appVersionIsOlder(ApiConstants.appVersion, parsed.minVersion!.trim());
    if (parsed.forceUpdate || belowMinimum) {
      final note = parsed.message?.trim().isNotEmpty == true
          ? parsed.message!
          : (parsed.latestVersion?.trim().isNotEmpty == true
              ? 'نسخه ${parsed.latestVersion} منتشر شده است. برنامه را به‌روزرسانی کنید.'
              : 'به‌روزرسانی برنامه لازم است');
      return SplashResult(
        decision: SplashDecision.blocked,
        message: note,
        updateUrl: parsed.updateUrl ?? parsed.apkUrl,
      );
    }
    if (parsed.maintenance) {
      return SplashResult(
        decision: SplashDecision.blocked,
        message: parsed.message?.trim().isNotEmpty == true
            ? parsed.message
            : 'سامانه در حال به‌روزرسانی است',
      );
    }
    return const SplashResult.ready();
  }
}
