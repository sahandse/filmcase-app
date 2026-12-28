import 'package:filmcase/core/di/injection_container.dart';
import 'package:filmcase/core/storage/auth_storage.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ads_config_service.dart';
import 'domain/usecases/load_ads_config_usecase.dart';

@module
abstract class AdsConfigModule {
  @lazySingleton
  AdsConfigService adsConfigService(
    LoadAdsConfigUseCase usecase,
    AuthStorage auth,
    SharedPreferences prefs,
  ) =>
      AdsConfigService(usecase, auth, prefs);
}