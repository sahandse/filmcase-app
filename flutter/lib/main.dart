import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/di/service_locator.dart';
import 'features/ads/ads_config_service.dart';
import 'features/tv/tv_catalog.dart';
import 'core/family/family_mode.dart';
import 'core/notifications/new_episodes_notifier.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupLocator();
  await TvDevice.init();
  await FamilyMode.init();
  await NewEpisodesNotifier.init();
  runApp(const FilmCaseApp());
  AdsConfigService.instance.start(tv:TvDevice.active);
}

class FilmCaseApp extends StatelessWidget {
  const FilmCaseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'FilmCase',
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      theme: TvDevice.active ? TvTheme.dark() : AppTheme.dark(),
      darkTheme: TvDevice.active ? TvTheme.dark() : AppTheme.dark(),
      themeMode: ThemeMode.dark,
      routerConfig: appRouter,
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
