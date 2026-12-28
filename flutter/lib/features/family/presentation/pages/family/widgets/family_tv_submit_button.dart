import 'package:filmcase/features/tv/tv_catalog.dart';
import 'package:flutter/material.dart';

/// دکمه اصلی صفحه تلویزیون برای فعال یا غیرفعال کردن حالت کودک.
class FamilyTvSubmitButton extends StatelessWidget {
  const FamilyTvSubmitButton({
    super.key,
    required this.active,
    required this.onPressed,
  });

  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TvFocusTile(
      onPressed: onPressed,
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 40),
        decoration: BoxDecoration(color: const Color(0xFFFF8A00), borderRadius: BorderRadius.circular(10)),
        child: Center(
          child: Text(
            active ? 'تأیید والدین' : 'فعال‌سازی',
            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w800, fontSize: 16),
          ),
        ),
      ),
    );
  }
}
