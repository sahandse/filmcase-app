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
import '../../features/genres/data/datasources/genre_catalogue.dart' as _i1062;
import '../../features/genres/data/repositories/genre_archive_repository_impl.dart'
    as _i79;
import '../../features/genres/domain/repository/genre_archive_repository.dart'
    as _i380;
import '../../features/genres/domain/usecases/load_genre_archive_usecase.dart'
    as _i260;
import '../../features/genres/presentation/pages/genre_archive/controller/cubit/genre_archive_cubit.dart'
    as _i768;
import '../../features/updates/data/datasources/content_updates_remote_datasource.dart'
    as _i185;
import '../../features/updates/data/repositories/content_updates_repository_impl.dart'
    as _i67;
import '../../features/updates/domain/repository/content_updates_repository.dart'
    as _i86;
import '../../features/updates/domain/usecases/load_content_updates_usecase.dart'
    as _i417;
import '../../features/updates/presentation/pages/content_updates/controller/cubit/content_updates_cubit.dart'
    as _i844;
import '../../features/watchlist/data/datasources/watchlist_local_datasource.dart'
    as _i105;
import '../../features/watchlist/data/datasources/watchlist_remote_datasource.dart'
    as _i205;
import '../../features/watchlist/data/repositories/watchlist_repository_impl.dart'
    as _i967;
import '../../features/watchlist/domain/repository/watchlist_repository.dart'
    as _i132;
import '../../features/watchlist/domain/usecases/load_watchlist_usecase.dart'
    as _i642;
import '../../features/watchlist/domain/usecases/remove_watchlist_item_usecase.dart'
    as _i444;
import '../../features/watchlist/presentation/pages/watchlist/controller/cubit/watchlist_cubit.dart'
    as _i492;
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
    gh.lazySingleton<_i105.WatchlistLocalDataSource>(
      () => _i105.WatchlistLocalDataSource(gh<_i460.SharedPreferences>()),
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
    gh.lazySingleton<_i1062.GenreCatalogue>(
      () => _i1062.GenreCatalogue(gh<_i277.ApiClient>()),
    );
    gh.lazySingleton<_i380.GenreArchiveRepository>(
      () => _i79.GenreArchiveRepositoryImpl(gh<_i1062.GenreCatalogue>()),
    );
    gh.lazySingleton<_i185.ContentUpdatesRemoteDataSource>(
      () => _i185.ContentUpdatesRemoteDataSource(gh<_i277.ApiClient>()),
    );
    gh.lazySingleton<_i260.LoadGenreArchiveUseCase>(
      () => _i260.LoadGenreArchiveUseCase(gh<_i380.GenreArchiveRepository>()),
    );
    gh.lazySingleton<_i4.AuthRepository>(
      () => _i4.AuthRepository(
        api: gh<_i277.ApiClient>(),
        storage: gh<_i3.AuthStorage>(),
      ),
    );
    gh.lazySingleton<_i86.ContentUpdatesRepository>(
      () => _i67.ContentUpdatesRepositoryImpl(
        gh<_i185.ContentUpdatesRemoteDataSource>(),
      ),
    );
    gh.factory<_i768.GenreArchiveCubit>(
      () => _i768.GenreArchiveCubit(gh<_i260.LoadGenreArchiveUseCase>()),
    );
    gh.lazySingleton<_i417.LoadContentUpdatesUseCase>(
      () =>
          _i417.LoadContentUpdatesUseCase(gh<_i86.ContentUpdatesRepository>()),
    );
    gh.lazySingleton<_i205.WatchlistRemoteDataSource>(
      () => _i205.WatchlistRemoteDataSource(
        api: gh<_i277.ApiClient>(),
        auth: gh<_i4.AuthRepository>(),
      ),
    );
    gh.lazySingleton<_i132.WatchlistRepository>(
      () => _i967.WatchlistRepositoryImpl(
        gh<_i105.WatchlistLocalDataSource>(),
        gh<_i205.WatchlistRemoteDataSource>(),
      ),
    );
    gh.factory<_i844.ContentUpdatesCubit>(
      () => _i844.ContentUpdatesCubit(gh<_i417.LoadContentUpdatesUseCase>()),
    );
    gh.lazySingleton<_i642.LoadWatchlistUseCase>(
      () => _i642.LoadWatchlistUseCase(gh<_i132.WatchlistRepository>()),
    );
    gh.lazySingleton<_i444.RemoveWatchlistItemUseCase>(
      () => _i444.RemoveWatchlistItemUseCase(gh<_i132.WatchlistRepository>()),
    );
    gh.factory<_i492.WatchlistCubit>(
      () => _i492.WatchlistCubit(
        gh<_i642.LoadWatchlistUseCase>(),
        gh<_i444.RemoveWatchlistItemUseCase>(),
      ),
    );
    return this;
  }
}

class _$RegisterModule extends _i291.RegisterModule {}
