import '../entities/splash_result.dart';

/// قرارداد بررسی تنظیمات اپلیکیشن در شروع برنامه.
abstract class SplashRepository {
  Future<SplashResult> resolve();
}
