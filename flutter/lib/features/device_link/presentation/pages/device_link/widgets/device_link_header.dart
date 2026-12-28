import 'package:filmcase/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// سربرگ کارت ورود آسان: آیکون، عنوان و توضیح.
class DeviceLinkHeader extends StatelessWidget {
  const DeviceLinkHeader({super.key, required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Icon(
        done ? Icons.check_circle_outline : Icons.qr_code_2,
        size: 56,
        color: AppColors.primary,
      ),
      const SizedBox(height: 14),
      const Text(
        'ورود آسان به وب و تلویزیون',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      const Text(
        'QR وب یا تلویزیون را اسکن کنید یا کد شش‌رقمی را وارد کنید.',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.muted, fontSize: 13),
      ),
      const SizedBox(height: 20),
    ]);
  }
}
