import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/media_source.dart';

class DownloadOptionsSheet extends StatelessWidget {
  final MediaVersion source;
  final String titleName;

  const DownloadOptionsSheet({
    super.key,
    required this.source,
    required this.titleName,
  });

  static Future<void> show(
    BuildContext context, {
    required MediaVersion source,
    required String titleName,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: DownloadOptionsSheet(source: source, titleName: titleName),
      ),
    );
  }

  Future<void> _copyLink(BuildContext context) async {
    final url = source.downloadUrl;
    if (url == null || url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لینک دانلود معتبری برای این نسخه موجود نیست.')),
      );
      return;
    }
    await Clipboard.setData(ClipboardData(text: url));
    if (!context.mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('لینک دانلود با موفقیت کپی شد.')),
    );
  }

  Future<void> _openExternalDownloader(
    BuildContext context, {
    required String appName,
    required String packageId,
    required String fallbackStoreUrl,
  }) async {
    final url = source.downloadUrl;
    if (url == null || url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لینک دانلود معتبری برای این نسخه موجود نیست.')),
      );
      return;
    }

    final encodedUrl = Uri.encodeComponent(url);
    final intentUri = Uri.parse(
      'intent:$encodedUrl#Intent;action=android.intent.action.VIEW;package=$packageId;end',
    );

    try {
      if (await canLaunchUrl(intentUri)) {
        await launchUrl(intentUri, mode: LaunchMode.externalApplication);
        if (context.mounted) Navigator.of(context).pop();
        return;
      }
    } catch (_) {
      // Fallback to store/install prompt below
    }

    if (!context.mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('برنامه $appName روی دستگاه یافت نشد.'),
        action: SnackBarAction(
          label: 'نصب',
          onPressed: () {
            launchUrl(Uri.parse(fallbackStoreUrl), mode: LaunchMode.externalApplication);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subtitleParts = <String>[
      if (source.qualityDisplay.isNotEmpty) source.qualityDisplay,
      if (source.sizeLabel.isNotEmpty) source.sizeLabel,
    ];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titleName,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (subtitleParts.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                subtitleParts.join(' • '),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.copy_rounded),
              title: const Text('کپی لینک دانلود'),
              onTap: () => _copyLink(context),
            ),
            ListTile(
              leading: const Icon(Icons.download_for_offline_outlined),
              title: const Text('دانلود با ADM'),
              onTap: () => _openExternalDownloader(
                context,
                appName: 'ADM',
                packageId: 'com.dv.adm',
                fallbackStoreUrl: 'https://play.google.com/store/apps/details?id=com.dv.adm',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.bolt_rounded),
              title: const Text('دانلود با تندرو'),
              onTap: () => _openExternalDownloader(
                context,
                appName: 'تندرو',
                packageId: 'ir.tondro.app',
                fallbackStoreUrl: 'http://cafebazaar.ir/app/?id=ir.tondro.app',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
