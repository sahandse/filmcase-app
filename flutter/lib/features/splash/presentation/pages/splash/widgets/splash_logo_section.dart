import 'package:filmcase/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// لوگو و نام برنامه در صفحه شروع.
class SplashLogoSection extends StatelessWidget {
  const SplashLogoSection({super.key});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.scale(scale: .88 + .12 * value, child: child),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 132,
            height: 132,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: RadialGradient(colors: [
                AppColors.primary.withValues(alpha: .22),
                Colors.transparent,
              ]),
            ),
            child: Image.asset(
              'assets/images/filmcase_logo.png',
              width: 92,
              height: 92,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 18),
          const Text('فیلم کیس', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text('FilmCase', style: TextStyle(fontSize: 14, color: AppColors.primary)),
          const SizedBox(height: 36),
        ],
      ),
    );
  }
}
