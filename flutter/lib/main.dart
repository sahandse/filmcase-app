import 'package:flutter/material.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:media_kit/media_kit.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:path_provider/path_provider.dart';

import 'core/di/injection_container.dart';
import 'features/ads/ads_config_service.dart';
import 'features/tv/tv_catalog.dart';
import 'core/family/family_mode.dart';
import 'core/notifications/new_episodes_notifier.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try { MediaKit.ensureInitialized(); } catch (_) { /* Native fallback remains available. */ }
  await configureDependencies();
  try {
    HydratedBloc.storage = await HydratedStorage.build(
      storageDirectory: await getApplicationSupportDirectory(),
    );
  } catch (_) { /* App still runs without hydrated storage. */ }
  await TvDevice.init();
  final imageCache = PaintingBinding.instance.imageCache;
  imageCache.maximumSize = TvDevice.active ? 160 : 120;
  imageCache.maximumSizeBytes = (TvDevice.active ? 80 : 48) * 1024 * 1024;
  await FamilyMode.init();
  await NewEpisodesNotifier.init();
  runApp(const FilmCaseApp());
  AdsConfigService.instance.start(tv:TvDevice.active);
}

class FilmCaseApp extends StatelessWidget {
  const FilmCaseApp({super.key});
  static final ThemeData _mobileTheme = AppTheme.dark();
  static final ThemeData _tvTheme = TvTheme.dark();

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'FilmCase',
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      theme: TvDevice.active ? _tvTheme : _mobileTheme,
      darkTheme: TvDevice.active ? _tvTheme : _mobileTheme,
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
