import 'package:filmcase/core/theme/app_theme.dart';
import 'package:filmcase/core/ui/persian_date.dart';
import 'package:flutter/material.dart';

/// دکمه انتخاب تب فیلم‌ها یا سریال‌ها در لیست علاقه‌مندی.
class WatchlistTabButton extends StatelessWidget {
  const WatchlistTabButton({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? AppColors.primary : const Color(0xFF2E2E2E),
                width: 3,
              ),
            ),
          ),
          child: Text(
            '$label (${toPersianDigits(count)})',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: selected ? AppColors.primary : Colors.white70,
            ),
          ),
        ),
      ),
    );
  }
}
