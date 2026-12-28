import 'package:flutter/material.dart';

/// بخش همگام‌سازی موقعیت پخش (ادامه تماشا).
class SyncProgressSection extends StatelessWidget {
  const SyncProgressSection({
    super.key,
    required this.busy,
    required this.progressCount,
    required this.onUpload,
    required this.onDownload,
  });

  final bool busy;
  final int? progressCount;
  final VoidCallback onUpload;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Divider(height: 32),
      const Text(
        'ادامه تماشا',
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
      ),
      if (progressCount != null) Text('موقعیت‌های سرور: $progressCount'),
      OutlinedButton.icon(
        onPressed: busy ? null : onUpload,
        icon: const Icon(Icons.cloud_upload_outlined),
        label: const Text('ارسال موقعیت‌های جدید'),
      ),
      OutlinedButton.icon(
        onPressed: busy ? null : onDownload,
        icon: const Icon(Icons.cloud_download_outlined),
        label: const Text('دریافت موقعیت پخش'),
      ),
    ]);
  }
}
