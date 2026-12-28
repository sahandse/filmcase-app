// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

import 'package:flutter_secure_storage/flutter_secure_storage.dart' as _i3;
import 'package:get_it/get_it.dart' as _i1;
import 'package:injectable/injectable.dart' as _i2;
import 'package:shared_preferences/shared_preferences.dart' as _i4;

import '../../features/auth/auth_repository.dart' as _i5;
import '../../features/downloads/download_repository.dart' as _i6;
import '../api/api_client.dart' as _i7;
import '../storage/auth_storage.dart' as _i8;
import 'register_module.dart' as _i9;

extension GetItInjectableX on _i1.GetIt {
  Future<_i1.GetIt> init({
    String? environment,
    _i2.EnvironmentFilter? environmentFilter,
  }) async {
    final gh = _i2.GetItHelper(this, environment, environmentFilter);
    final registerModule = _$RegisterModule();
    await gh.factoryAsync<_i4.SharedPreferences>(
      () => registerModule.prefs,
      preResolve: true,
    );
    gh.lazySingleton<_i3.FlutterSecureStorage>(
      () => registerModule.secureStorage,
    );
    gh.lazySingleton<_i8.AuthStorage>(
      () => _i8.AuthStorage(
        gh<_i4.SharedPreferences>(),
        gh<_i3.FlutterSecureStorage>(),
      ),
    );
    gh.lazySingleton<_i7.ApiClient>(
      () => _i7.ApiClient(authStorage: gh<_i8.AuthStorage>()),
    );
    gh.lazySingleton<_i5.AuthRepository>(
      () => _i5.AuthRepository(
        api: gh<_i7.ApiClient>(),
        storage: gh<_i8.AuthStorage>(),
      ),
    );
    gh.lazySingleton<_i6.DownloadRepository>(
      () => _i6.DownloadRepository(gh<_i4.SharedPreferences>()),
    );
    return this;
  }
}

class _$RegisterModule extends _i9.RegisterModule {}
