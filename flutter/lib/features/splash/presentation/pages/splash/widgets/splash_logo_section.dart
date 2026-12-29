import 'package:filmcase/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// لوگو و نام برنامه در صفحه شروع با درخشش ملایم نارنجی.
class SplashLogoSection extends StatelessWidget {
  const SplashLogoSection({super.key});

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 550);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.scale(scale: .88 + .12 * value, child: child),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 168,
            height: 168,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                AppColors.primary.withValues(alpha: .28),
                AppColors.primary.withValues(alpha: .08),
                Colors.transparent,
              ], stops: const [0, .45, 1]),
            ),
            child: Image.asset(
              'assets/images/filmcase_logo.png',
              width: 88,
              height: 88,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 10),
          const Text('فیلم کیس', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Container(
            width: 36,
            height: 3,
            decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 8),
          const Text('FilmCase', style: TextStyle(fontSize: 13, color: AppColors.muted, letterSpacing: 1.4)),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
