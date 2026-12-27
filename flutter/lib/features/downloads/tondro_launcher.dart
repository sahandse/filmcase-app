import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

const String tondroPackage = 'ir.tondro.app';
const String tondroInstallUrl = 'https://cafebazaar.ir/app/?id=ir.tondro.app';

enum TondroOpenResult { opened, notInstalled, failed }

/// Opens the movie file link in the Tondro download manager when it is
/// installed. Returns [TondroOpenResult.notInstalled] so the caller can offer
/// the install link, and [TondroOpenResult.failed] for other launch errors.
Future<TondroOpenResult> openInTondro(String url) async {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      final view = AndroidIntent(
        action: 'action_view',
        data: url,
        package: tondroPackage,
        flags: const <int>[Flag.FLAG_ACTIVITY_NEW_TASK],
      );
      if (await view.canResolveActivity() == true) {
        await view.launch();
        return TondroOpenResult.opened;
      }
      final share = AndroidIntent(
        action: 'action_send',
        type: 'text/plain',
        package: tondroPackage,
        arguments: <String, dynamic>{'android.intent.extra.TEXT': url},
        flags: const <int>[Flag.FLAG_ACTIVITY_NEW_TASK],
      );
      if (await share.canResolveActivity() == true) {
        await share.launch();
        return TondroOpenResult.opened;
      }
      return TondroOpenResult.notInstalled;
    } catch (_) {
      return TondroOpenResult.failed;
    }
  }
  try {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    return ok ? TondroOpenResult.opened : TondroOpenResult.failed;
  } catch (_) {
    return TondroOpenResult.failed;
  }
}
