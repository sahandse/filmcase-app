import 'package:equatable/equatable.dart';

/// وضعیت تصمیم صفحه شروع: ادامه به خانه یا توقف با پیام.
enum SplashDecision { ready, blocked }

/// نتیجه بررسی تنظیمات اپلیکیشن در شروع برنامه.
class SplashResult extends Equatable {
  const SplashResult({required this.decision, this.message, this.updateUrl});

  const SplashResult.ready() : this(decision: SplashDecision.ready);

  final SplashDecision decision;
  final String? message;
  final String? updateUrl;

  bool get isReady => decision == SplashDecision.ready;

  @override
  List<Object?> get props => [decision, message, updateUrl];
}
