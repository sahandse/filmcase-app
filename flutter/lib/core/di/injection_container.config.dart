// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:flutter_secure_storage/flutter_secure_storage.dart' as _i558;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:shared_preferences/shared_preferences.dart' as _i460;

import '../../features/auth/auth_repository.dart' as _i4;
import '../../features/downloads/download_repository.dart' as _i378;
import '../api/api_client.dart' as _i277;
import '../storage/auth_storage.dart' as _i3;
import 'register_module.dart' as _i291;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  Future<_i174.GetIt> init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) async {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final registerModule = _$RegisterModule();
    await gh.factoryAsync<_i460.SharedPreferences>(
      () => registerModule.prefs,
      preResolve: true,
    );
    gh.lazySingleton<_i558.FlutterSecureStorage>(
      () => registerModule.secureStorage,
    );
    gh.lazySingleton<_i378.DownloadRepository>(
      () => _i378.DownloadRepository(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i3.AuthStorage>(
      () => _i3.AuthStorage(
        gh<_i460.SharedPreferences>(),
        gh<_i558.FlutterSecureStorage>(),
      ),
    );
    gh.lazySingleton<_i277.ApiClient>(
      () => _i277.ApiClient(authStorage: gh<_i3.AuthStorage>()),
    );
    gh.lazySingleton<_i4.AuthRepository>(
      () => _i4.AuthRepository(
        api: gh<_i277.ApiClient>(),
        storage: gh<_i3.AuthStorage>(),
      ),
    );
    return this;
  }
}

class _$RegisterModule extends _i291.RegisterModule {}
