import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

const String tondroPackage = 'ir.tondro.app';
const String tondroInstallUrl = 'https://cafebazaar.ir/app/?id=ir.tondro.app';

/// Full Android action names. android_intent_plus keeps unknown short names
/// unchanged, so `action_send` would be sent as-is and never match Tondro.
const String tondroViewAction = 'android.intent.action.VIEW';
const String tondroSendAction = 'android.intent.action.SEND';
const String tondroExtraText = 'android.intent.extra.TEXT';

enum TondroOpenResult { opened, notInstalled, failed }

/// Opens the movie file link in the Tondro download manager when it is
/// installed. Tondro accepts shared text (ACTION_SEND) and may also accept
/// direct links (ACTION_VIEW). Returns [TondroOpenResult.notInstalled] so the
/// caller can offer the install link, and [TondroOpenResult.failed] for other
/// launch errors.
Future<TondroOpenResult> openInTondro(String url) async {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      final view = AndroidIntent(
        action: tondroViewAction,
        data: url,
        package: tondroPackage,
        flags: const <int>[Flag.FLAG_ACTIVITY_NEW_TASK],
      );
      if (await view.canResolveActivity() == true) {
        await view.launch();
        return TondroOpenResult.opened;
      }
      final share = AndroidIntent(
        action: tondroSendAction,
        type: 'text/plain',
        package: tondroPackage,
        arguments: <String, dynamic>{tondroExtraText: url},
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
