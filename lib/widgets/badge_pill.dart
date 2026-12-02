import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/persian_utils.dart';

class BadgePill extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color backgroundColor;
  final Color textColor;
  final double fontSize;

  const BadgePill({
    super.key,
    required this.text,
    this.icon,
    this.backgroundColor = AppTheme.badgeGlass,
    this.textColor = AppTheme.textPrimary,
    this.fontSize = 11,
  });

  factory BadgePill.rating(double rating) {
    return BadgePill(
      text: PersianUtils.toPersianDigits(rating.toStringAsFixed(1)),
      icon: Icons.star_rounded,
      backgroundColor: const Color(0x33F59E0B),
      textColor: AppTheme.ratingStar,
    );
  }

  factory BadgePill.dubbed() {
    return const BadgePill(
      text: 'دوبله فارسی',
      icon: Icons.volume_up_rounded,
      backgroundColor: Color(0x2B10B981),
      textColor: AppTheme.badgeDubbed,
    );
  }

  factory BadgePill.subtitled() {
    return const BadgePill(
      text: 'زیرنویس',
      icon: Icons.subtitles_rounded,
      backgroundColor: Color(0x2B3B82F6),
      textColor: AppTheme.badgeSubtitled,
    );
  }

  factory BadgePill.series() {
    return const BadgePill(
      text: 'سریال',
      icon: Icons.layers_rounded,
      backgroundColor: Color(0x33FFA41B),
      textColor: AppTheme.primary,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: textColor.withValues(alpha: 0.2), width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 2, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: TextStyle(
              color: textColor,
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              fontFamily: AppTheme.fontFamily,
            ),
          ),
        ],
      ),
    );
  }
}
