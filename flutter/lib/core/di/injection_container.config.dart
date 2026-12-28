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

import '../../features/actors/data/datasources/actors_local_datasource.dart'
    as _i342;
import '../../features/actors/data/datasources/actors_remote_datasource.dart'
    as _i1002;
import '../../features/actors/data/repositories/actors_repository_impl.dart'
    as _i927;
import '../../features/actors/domain/repository/actors_repository.dart'
    as _i635;
import '../../features/actors/domain/usecases/load_actor_titles_usecase.dart'
    as _i1064;
import '../../features/actors/domain/usecases/load_actors_usecase.dart'
    as _i906;
import '../../features/actors/domain/usecases/toggle_followed_actor_usecase.dart'
    as _i720;
import '../../features/actors/presentation/pages/actor_titles/controller/cubit/actor_titles_cubit.dart'
    as _i290;
import '../../features/actors/presentation/pages/actors/controller/cubit/actors_cubit.dart'
    as _i891;
import '../../features/ads/ads_config_module.dart' as _i312;
import '../../features/ads/ads_config_service.dart' as _i305;
import '../../features/ads/data/datasources/ads_config_remote_datasource.dart'
    as _i841;
import '../../features/ads/data/repositories/ads_config_repository_impl.dart'
    as _i760;
import '../../features/ads/domain/repository/ads_config_repository.dart'
    as _i585;
import '../../features/ads/domain/usecases/load_ads_config_usecase.dart'
    as _i705;
import '../../features/auth/data/repositories/auth_repository_impl.dart'
    as _i153;
import '../../features/auth/domain/repository/auth_repository.dart' as _i961;
import '../../features/auth/domain/usecases/accept_device_login_usecase.dart'
    as _i605;
import '../../features/auth/domain/usecases/is_logged_in_usecase.dart' as _i48;
import '../../features/auth/domain/usecases/login_usecase.dart' as _i188;
import '../../features/auth/domain/usecases/login_with_google_usecase.dart'
    as _i57;
import '../../features/auth/domain/usecases/login_with_telegram_usecase.dart'
    as _i639;
import '../../features/auth/domain/usecases/logout_usecase.dart' as _i48;
import '../../features/auth/domain/usecases/me_usecase.dart' as _i365;
import '../../features/auth/domain/usecases/register_usecase.dart' as _i941;
import '../../features/auth/domain/usecases/save_birthdate_usecase.dart'
    as _i339;
import '../../features/auth/domain/usecases/start_sms_usecase.dart' as _i432;
import '../../features/auth/domain/usecases/token_usecase.dart' as _i677;
import '../../features/auth/domain/usecases/update_profile_usecase.dart'
    as _i798;
import '../../features/auth/domain/usecases/verify_sms_usecase.dart' as _i365;
import '../../features/auth/presentation/pages/auth/controller/cubit/auth_cubit.dart'
    as _i126;
import '../../features/browse/data/datasources/browse_remote_datasource.dart'
    as _i454;
import '../../features/browse/data/repositories/browse_repository_impl.dart'
    as _i791;
import '../../features/browse/domain/repository/browse_repository.dart'
    as _i767;
import '../../features/browse/domain/usecases/fetch_browse_page_usecase.dart'
    as _i718;
import '../../features/browse/domain/usecases/load_browse_genres_usecase.dart'
    as _i144;
import '../../features/browse/presentation/pages/browse/controller/cubit/browse_cubit.dart'
    as _i321;
import '../../features/calendar/data/datasources/release_calendar_remote_datasource.dart'
    as _i759;
import '../../features/calendar/data/repositories/release_calendar_repository_impl.dart'
    as _i364;
import '../../features/calendar/domain/repository/release_calendar_repository.dart'
    as _i334;
import '../../features/calendar/domain/usecases/load_release_calendar_usecase.dart'
    as _i509;
import '../../features/calendar/presentation/pages/release_calendar/controller/cubit/release_calendar_cubit.dart'
    as _i406;
import '../../features/detail/data/datasources/detail_remote_datasource.dart'
    as _i365;
import '../../features/detail/data/repositories/detail_repository_impl.dart'
    as _i540;
import '../../features/detail/domain/repository/detail_repository.dart'
    as _i831;
import '../../features/detail/domain/usecases/load_detail_usecase.dart'
    as _i195;
import '../../features/detail/presentation/pages/detail/controller/cubit/detail_cubit.dart'
    as _i353;
import '../../features/device_link/data/datasources/device_link_remote_datasource.dart'
    as _i417;
import '../../features/device_link/data/repositories/device_link_repository_impl.dart'
    as _i241;
import '../../features/device_link/domain/repository/device_link_repository.dart'
    as _i689;
import '../../features/device_link/domain/usecases/approve_device_login_usecase.dart'
    as _i689;
import '../../features/device_link/domain/usecases/check_device_link_login_usecase.dart'
    as _i726;
import '../../features/device_link/domain/usecases/extract_device_code_usecase.dart'
    as _i72;
import '../../features/device_link/presentation/pages/device_link/controller/cubit/device_link_cubit.dart'
    as _i461;
import '../../features/downloads/download_repository.dart' as _i378;
import '../../features/downloads/presentation/pages/downloads/controller/cubit/downloads_cubit.dart'
    as _i496;
import '../../features/family/data/repositories/family_lock_repository_impl.dart'
    as _i319;
import '../../features/family/domain/repository/family_lock_repository.dart'
    as _i583;
import '../../features/family/domain/usecases/activate_family_mode_usecase.dart'
    as _i608;
import '../../features/family/domain/usecases/deactivate_family_mode_usecase.dart'
    as _i74;
import '../../features/family/domain/usecases/is_family_mode_enabled_usecase.dart'
    as _i606;
import '../../features/family/presentation/pages/family/controller/cubit/family_cubit.dart'
    as _i779;
import '../../features/genres/data/datasources/genre_catalogue.dart' as _i1062;
import '../../features/genres/data/repositories/genre_archive_repository_impl.dart'
    as _i79;
import '../../features/genres/domain/repository/genre_archive_repository.dart'
    as _i380;
import '../../features/genres/domain/usecases/load_genre_archive_usecase.dart'
    as _i260;
import '../../features/genres/presentation/pages/genre_archive/controller/cubit/genre_archive_cubit.dart'
    as _i768;
import '../../features/history/data/datasources/history_local_datasource.dart'
    as _i665;
import '../../features/history/data/repositories/history_repository_impl.dart'
    as _i751;
import '../../features/history/domain/repository/history_repository.dart'
    as _i757;
import '../../features/history/domain/usecases/clear_watch_history_usecase.dart'
    as _i270;
import '../../features/history/domain/usecases/load_watch_history_usecase.dart'
    as _i631;
import '../../features/history/domain/usecases/remove_watch_history_entry_usecase.dart'
    as _i57;
import '../../features/history/domain/usecases/watch_history_changes_usecase.dart'
    as _i834;
import '../../features/history/presentation/pages/history/controller/cubit/history_cubit.dart'
    as _i328;
import '../../features/home/data/datasources/home_remote_datasource.dart'
    as _i278;
import '../../features/home/data/repositories/home_repository_impl.dart'
    as _i76;
import '../../features/home/domain/repository/home_repository.dart' as _i541;
import '../../features/home/domain/usecases/load_home_feed_usecase.dart'
    as _i276;
import '../../features/home/domain/usecases/load_site_genres_usecase.dart'
    as _i866;
import '../../features/home/presentation/pages/home/controller/cubit/home_cubit.dart'
    as _i709;
import '../../features/imdb_hub/data/datasources/imdb_hub_remote_datasource.dart'
    as _i618;
import '../../features/imdb_hub/data/repositories/imdb_hub_repository_impl.dart'
    as _i135;
import '../../features/imdb_hub/domain/repository/imdb_hub_repository.dart'
    as _i939;
import '../../features/imdb_hub/domain/usecases/load_imdb_hub_usecase.dart'
    as _i682;
import '../../features/imdb_hub/presentation/pages/imdb_hub/controller/cubit/imdb_hub_cubit.dart'
    as _i565;
import '../../features/library/data/datasources/library_local_datasource.dart'
    as _i534;
import '../../features/library/data/repositories/library_repository_impl.dart'
    as _i912;
import '../../features/library/domain/repository/library_repository.dart'
    as _i401;
import '../../features/library/domain/usecases/load_personal_library_usecase.dart'
    as _i108;
import '../../features/library/domain/usecases/watch_library_changes_usecase.dart'
    as _i753;
import '../../features/library/presentation/pages/personal_library/controller/cubit/personal_library_cubit.dart'
    as _i991;
import '../../features/player/presentation/pages/player/controller/cubit/player_cubit.dart'
    as _i968;
import '../../features/profile/presentation/pages/profile/controller/cubit/profile_cubit.dart'
    as _i163;
import '../../features/reels/data/datasources/reels_remote_datasource.dart'
    as _i876;
import '../../features/reels/data/repositories/reels_repository_impl.dart'
    as _i1070;
import '../../features/reels/domain/repository/reels_repository.dart' as _i68;
import '../../features/reels/domain/usecases/load_reels_usecase.dart' as _i1056;
import '../../features/reels/presentation/pages/reels/controller/cubit/reels_cubit.dart'
    as _i287;
import '../../features/search/data/datasources/search_remote_datasource.dart'
    as _i879;
import '../../features/search/data/repositories/search_repository_impl.dart'
    as _i1017;
import '../../features/search/domain/repository/search_repository.dart'
    as _i535;
import '../../features/search/domain/usecases/fetch_search_page_usecase.dart'
    as _i704;
import '../../features/search/domain/usecases/load_search_history_usecase.dart'
    as _i500;
import '../../features/search/domain/usecases/save_search_history_usecase.dart'
    as _i236;
import '../../features/search/presentation/pages/search/controller/cubit/search_cubit.dart'
    as _i94;
import '../../features/settings/domain/usecases/load_release_config_usecase.dart'
    as _i829;
import '../../features/settings/presentation/pages/settings/controller/cubit/settings_cubit.dart'
    as _i691;
import '../../features/splash/data/datasources/splash_remote_datasource.dart'
    as _i220;
import '../../features/splash/data/repositories/splash_repository_impl.dart'
    as _i554;
import '../../features/splash/domain/repository/splash_repository.dart'
    as _i682;
import '../../features/splash/domain/usecases/resolve_splash_usecase.dart'
    as _i87;
import '../../features/splash/presentation/pages/splash/controller/cubit/splash_cubit.dart'
    as _i105;
import '../../features/support/data/datasources/support_remote_datasource.dart'
    as _i321;
import '../../features/support/data/repositories/support_repository_impl.dart'
    as _i387;
import '../../features/support/domain/repository/support_repository.dart'
    as _i762;
import '../../features/support/domain/usecases/create_support_ticket_usecase.dart'
    as _i379;
import '../../features/support/domain/usecases/is_support_logged_in_usecase.dart'
    as _i716;
import '../../features/support/domain/usecases/load_support_tickets_usecase.dart'
    as _i104;
import '../../features/support/domain/usecases/load_ticket_thread_usecase.dart'
    as _i173;
import '../../features/support/domain/usecases/send_ticket_message_usecase.dart'
    as _i612;
import '../../features/support/domain/usecases/submit_title_request_usecase.dart'
    as _i483;
import '../../features/support/presentation/pages/new_ticket/controller/cubit/new_ticket_cubit.dart'
    as _i506;
import '../../features/support/presentation/pages/support/controller/cubit/support_cubit.dart'
    as _i878;
import '../../features/support/presentation/pages/ticket_thread/controller/cubit/ticket_thread_cubit.dart'
    as _i640;
import '../../features/support/presentation/pages/title_request/controller/cubit/title_request_cubit.dart'
    as _i494;
import '../../features/sync/data/datasources/sync_remote_datasource.dart'
    as _i445;
import '../../features/sync/data/repositories/sync_repository_impl.dart'
    as _i91;
import '../../features/sync/domain/repository/sync_repository.dart' as _i133;
import '../../features/sync/domain/usecases/load_local_saved_count_usecase.dart'
    as _i424;
import '../../features/sync/domain/usecases/save_progress_usecase.dart'
    as _i645;
import '../../features/sync/domain/usecases/sync_progress_usecase.dart'
    as _i181;
import '../../features/sync/domain/usecases/sync_watchlist_usecase.dart'
    as _i121;
import '../../features/sync/presentation/pages/sync/controller/cubit/sync_cubit.dart'
    as _i421;
import '../../features/tv/data/datasources/tv_catalog_remote_datasource.dart'
    as _i974;
import '../../features/tv/data/repositories/tv_catalog_repository_impl.dart'
    as _i606;
import '../../features/tv/domain/repository/tv_catalog_repository.dart'
    as _i1023;
import '../../features/tv/domain/usecases/fetch_tv_home_usecase.dart' as _i623;
import '../../features/tv/domain/usecases/fetch_tv_titles_usecase.dart'
    as _i942;
import '../../features/tv/domain/usecases/load_tv_genres_usecase.dart' as _i664;
import '../../features/tv/presentation/pages/tv_catalog/controller/cubit/tv_catalog_cubit.dart'
    as _i759;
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
import '../../features/watchlist/domain/usecases/add_watchlist_item_usecase.dart'
    as _i1057;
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
    final adsConfigModule = _$AdsConfigModule();
    await gh.factoryAsync<_i460.SharedPreferences>(
      () => registerModule.prefs,
      preResolve: true,
    );
    gh.lazySingleton<_i558.FlutterSecureStorage>(
      () => registerModule.secureStorage,
    );
    gh.lazySingleton<_i72.ExtractDeviceCodeUseCase>(
      () => const _i72.ExtractDeviceCodeUseCase(),
    );
    gh.lazySingleton<_i829.LoadReleaseConfigUseCase>(
      () => const _i829.LoadReleaseConfigUseCase(),
    );
    gh.lazySingleton<_i342.ActorsLocalDataSource>(
      () => _i342.ActorsLocalDataSource(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i378.DownloadRepository>(
      () => _i378.DownloadRepository(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i665.HistoryLocalDataSource>(
      () => _i665.HistoryLocalDataSource(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i618.ImdbHubRemoteDataSource>(
      () => _i618.ImdbHubRemoteDataSource(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i534.LibraryLocalDataSource>(
      () => _i534.LibraryLocalDataSource(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i500.LoadSearchHistoryUseCase>(
      () => _i500.LoadSearchHistoryUseCase(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i236.SaveSearchHistoryUseCase>(
      () => _i236.SaveSearchHistoryUseCase(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i105.WatchlistLocalDataSource>(
      () => _i105.WatchlistLocalDataSource(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i583.FamilyLockRepository>(
      () => const _i319.FamilyLockRepositoryImpl(),
    );
    gh.factory<_i691.SettingsCubit>(
      () => _i691.SettingsCubit(
        gh<_i460.SharedPreferences>(),
        gh<_i829.LoadReleaseConfigUseCase>(),
      ),
    );
    gh.factory<_i496.DownloadsCubit>(
      () => _i496.DownloadsCubit(gh<_i378.DownloadRepository>()),
    );
    gh.lazySingleton<_i3.AuthStorage>(
      () => _i3.AuthStorage(
        gh<_i460.SharedPreferences>(),
        gh<_i558.FlutterSecureStorage>(),
      ),
    );
    gh.lazySingleton<_i608.ActivateFamilyModeUseCase>(
      () => _i608.ActivateFamilyModeUseCase(gh<_i583.FamilyLockRepository>()),
    );
    gh.lazySingleton<_i74.DeactivateFamilyModeUseCase>(
      () => _i74.DeactivateFamilyModeUseCase(gh<_i583.FamilyLockRepository>()),
    );
    gh.lazySingleton<_i606.IsFamilyModeEnabledUseCase>(
      () => _i606.IsFamilyModeEnabledUseCase(gh<_i583.FamilyLockRepository>()),
    );
    gh.lazySingleton<_i757.HistoryRepository>(
      () => _i751.HistoryRepositoryImpl(gh<_i665.HistoryLocalDataSource>()),
    );
    gh.lazySingleton<_i401.LibraryRepository>(
      () => _i912.LibraryRepositoryImpl(gh<_i534.LibraryLocalDataSource>()),
    );
    gh.factory<_i779.FamilyCubit>(
      () => _i779.FamilyCubit(
        gh<_i606.IsFamilyModeEnabledUseCase>(),
        gh<_i608.ActivateFamilyModeUseCase>(),
        gh<_i74.DeactivateFamilyModeUseCase>(),
      ),
    );
    gh.lazySingleton<_i939.ImdbHubRepository>(
      () => _i135.ImdbHubRepositoryImpl(gh<_i618.ImdbHubRemoteDataSource>()),
    );
    gh.lazySingleton<_i108.LoadPersonalLibraryUseCase>(
      () => _i108.LoadPersonalLibraryUseCase(gh<_i401.LibraryRepository>()),
    );
    gh.lazySingleton<_i753.WatchLibraryChangesUseCase>(
      () => _i753.WatchLibraryChangesUseCase(gh<_i401.LibraryRepository>()),
    );
    gh.factory<_i991.PersonalLibraryCubit>(
      () => _i991.PersonalLibraryCubit(
        gh<_i108.LoadPersonalLibraryUseCase>(),
        gh<_i753.WatchLibraryChangesUseCase>(),
      ),
    );
    gh.lazySingleton<_i277.ApiClient>(
      () => _i277.ApiClient(authStorage: gh<_i3.AuthStorage>()),
    );
    gh.lazySingleton<_i270.ClearWatchHistoryUseCase>(
      () => _i270.ClearWatchHistoryUseCase(gh<_i757.HistoryRepository>()),
    );
    gh.lazySingleton<_i631.LoadWatchHistoryUseCase>(
      () => _i631.LoadWatchHistoryUseCase(gh<_i757.HistoryRepository>()),
    );
    gh.lazySingleton<_i57.RemoveWatchHistoryEntryUseCase>(
      () => _i57.RemoveWatchHistoryEntryUseCase(gh<_i757.HistoryRepository>()),
    );
    gh.lazySingleton<_i834.WatchHistoryChangesUseCase>(
      () => _i834.WatchHistoryChangesUseCase(gh<_i757.HistoryRepository>()),
    );
    gh.lazySingleton<_i1062.GenreCatalogue>(
      () => _i1062.GenreCatalogue(gh<_i277.ApiClient>()),
    );
    gh.lazySingleton<_i961.AuthRepository>(
      () => _i153.AuthRepositoryImpl(
        api: gh<_i277.ApiClient>(),
        storage: gh<_i3.AuthStorage>(),
      ),
    );
    gh.lazySingleton<_i682.LoadImdbHubUseCase>(
      () => _i682.LoadImdbHubUseCase(gh<_i939.ImdbHubRepository>()),
    );
    gh.factory<_i565.ImdbHubCubit>(
      () => _i565.ImdbHubCubit(gh<_i682.LoadImdbHubUseCase>()),
    );
    gh.factory<_i328.HistoryCubit>(
      () => _i328.HistoryCubit(
        gh<_i631.LoadWatchHistoryUseCase>(),
        gh<_i57.RemoveWatchHistoryEntryUseCase>(),
        gh<_i270.ClearWatchHistoryUseCase>(),
        gh<_i834.WatchHistoryChangesUseCase>(),
      ),
    );
    gh.lazySingleton<_i380.GenreArchiveRepository>(
      () => _i79.GenreArchiveRepositoryImpl(gh<_i1062.GenreCatalogue>()),
    );
    gh.lazySingleton<_i1002.ActorsRemoteDataSource>(
      () => _i1002.ActorsRemoteDataSource(gh<_i277.ApiClient>()),
    );
    gh.lazySingleton<_i841.AdsConfigRemoteDataSource>(
      () => _i841.AdsConfigRemoteDataSource(gh<_i277.ApiClient>()),
    );
    gh.lazySingleton<_i454.BrowseRemoteDataSource>(
      () => _i454.BrowseRemoteDataSource(gh<_i277.ApiClient>()),
    );
    gh.lazySingleton<_i759.ReleaseCalendarRemoteDataSource>(
      () => _i759.ReleaseCalendarRemoteDataSource(gh<_i277.ApiClient>()),
    );
    gh.lazySingleton<_i365.DetailRemoteDataSource>(
      () => _i365.DetailRemoteDataSource(gh<_i277.ApiClient>()),
    );
    gh.lazySingleton<_i278.HomeRemoteDataSource>(
      () => _i278.HomeRemoteDataSource(gh<_i277.ApiClient>()),
    );
    gh.lazySingleton<_i876.ReelsRemoteDataSource>(
      () => _i876.ReelsRemoteDataSource(gh<_i277.ApiClient>()),
    );
    gh.lazySingleton<_i879.SearchRemoteDataSource>(
      () => _i879.SearchRemoteDataSource(gh<_i277.ApiClient>()),
    );
    gh.lazySingleton<_i220.SplashRemoteDataSource>(
      () => _i220.SplashRemoteDataSource(gh<_i277.ApiClient>()),
    );
    gh.lazySingleton<_i321.SupportRemoteDataSource>(
      () => _i321.SupportRemoteDataSource(gh<_i277.ApiClient>()),
    );
    gh.lazySingleton<_i974.TvCatalogRemoteDataSource>(
      () => _i974.TvCatalogRemoteDataSource(gh<_i277.ApiClient>()),
    );
    gh.lazySingleton<_i185.ContentUpdatesRemoteDataSource>(
      () => _i185.ContentUpdatesRemoteDataSource(gh<_i277.ApiClient>()),
    );
    gh.lazySingleton<_i260.LoadGenreArchiveUseCase>(
      () => _i260.LoadGenreArchiveUseCase(gh<_i380.GenreArchiveRepository>()),
    );
    gh.lazySingleton<_i635.ActorsRepository>(
      () => _i927.ActorsRepositoryImpl(
        gh<_i1002.ActorsRemoteDataSource>(),
        gh<_i342.ActorsLocalDataSource>(),
      ),
    );
    gh.lazySingleton<_i762.SupportRepository>(
      () => _i387.SupportRepositoryImpl(
        gh<_i321.SupportRemoteDataSource>(),
        gh<_i961.AuthRepository>(),
      ),
    );
    gh.factory<_i163.ProfileCubit>(
      () => _i163.ProfileCubit(
        gh<_i961.AuthRepository>(),
        gh<_i3.AuthStorage>(),
        gh<_i460.SharedPreferences>(),
        gh<_i378.DownloadRepository>(),
      ),
    );
    gh.lazySingleton<_i605.AcceptDeviceLoginUseCase>(
      () => _i605.AcceptDeviceLoginUseCase(gh<_i961.AuthRepository>()),
    );
    gh.lazySingleton<_i48.IsLoggedInUseCase>(
      () => _i48.IsLoggedInUseCase(gh<_i961.AuthRepository>()),
    );
    gh.lazySingleton<_i188.LoginUseCase>(
      () => _i188.LoginUseCase(gh<_i961.AuthRepository>()),
    );
    gh.lazySingleton<_i57.LoginWithGoogleUseCase>(
      () => _i57.LoginWithGoogleUseCase(gh<_i961.AuthRepository>()),
    );
    gh.lazySingleton<_i639.LoginWithTelegramUseCase>(
      () => _i639.LoginWithTelegramUseCase(gh<_i961.AuthRepository>()),
    );
    gh.lazySingleton<_i48.LogoutUseCase>(
      () => _i48.LogoutUseCase(gh<_i961.AuthRepository>()),
    );
    gh.lazySingleton<_i365.MeUseCase>(
      () => _i365.MeUseCase(gh<_i961.AuthRepository>()),
    );
    gh.lazySingleton<_i941.RegisterUseCase>(
      () => _i941.RegisterUseCase(gh<_i961.AuthRepository>()),
    );
    gh.lazySingleton<_i339.SaveBirthdateUseCase>(
      () => _i339.SaveBirthdateUseCase(gh<_i961.AuthRepository>()),
    );
    gh.lazySingleton<_i432.StartSmsUseCase>(
      () => _i432.StartSmsUseCase(gh<_i961.AuthRepository>()),
    );
    gh.lazySingleton<_i677.TokenUseCase>(
      () => _i677.TokenUseCase(gh<_i961.AuthRepository>()),
    );
    gh.lazySingleton<_i798.UpdateProfileUseCase>(
      () => _i798.UpdateProfileUseCase(gh<_i961.AuthRepository>()),
    );
    gh.lazySingleton<_i365.VerifySmsUseCase>(
      () => _i365.VerifySmsUseCase(gh<_i961.AuthRepository>()),
    );
    gh.lazySingleton<_i417.DeviceLinkRemoteDataSource>(
      () => _i417.DeviceLinkRemoteDataSource(
        api: gh<_i277.ApiClient>(),
        auth: gh<_i961.AuthRepository>(),
      ),
    );
    gh.lazySingleton<_i445.SyncRemoteDataSource>(
      () => _i445.SyncRemoteDataSource(
        api: gh<_i277.ApiClient>(),
        auth: gh<_i961.AuthRepository>(),
      ),
    );
    gh.lazySingleton<_i205.WatchlistRemoteDataSource>(
      () => _i205.WatchlistRemoteDataSource(
        api: gh<_i277.ApiClient>(),
        auth: gh<_i961.AuthRepository>(),
      ),
    );
    gh.lazySingleton<_i1023.TvCatalogRepository>(
      () =>
          _i606.TvCatalogRepositoryImpl(gh<_i974.TvCatalogRemoteDataSource>()),
    );
    gh.lazySingleton<_i541.HomeRepository>(
      () => _i76.HomeRepositoryImpl(
        gh<_i278.HomeRemoteDataSource>(),
        gh<_i1062.GenreCatalogue>(),
      ),
    );
    gh.lazySingleton<_i132.WatchlistRepository>(
      () => _i967.WatchlistRepositoryImpl(
        gh<_i105.WatchlistLocalDataSource>(),
        gh<_i205.WatchlistRemoteDataSource>(),
      ),
    );
    gh.lazySingleton<_i1064.LoadActorTitlesUseCase>(
      () => _i1064.LoadActorTitlesUseCase(gh<_i635.ActorsRepository>()),
    );
    gh.lazySingleton<_i906.LoadActorsUseCase>(
      () => _i906.LoadActorsUseCase(gh<_i635.ActorsRepository>()),
    );
    gh.lazySingleton<_i720.ToggleFollowedActorUseCase>(
      () => _i720.ToggleFollowedActorUseCase(gh<_i635.ActorsRepository>()),
    );
    gh.lazySingleton<_i767.BrowseRepository>(
      () => _i791.BrowseRepositoryImpl(gh<_i454.BrowseRemoteDataSource>()),
    );
    gh.lazySingleton<_i379.CreateSupportTicketUseCase>(
      () => _i379.CreateSupportTicketUseCase(gh<_i762.SupportRepository>()),
    );
    gh.lazySingleton<_i716.IsSupportLoggedInUseCase>(
      () => _i716.IsSupportLoggedInUseCase(gh<_i762.SupportRepository>()),
    );
    gh.lazySingleton<_i104.LoadSupportTicketsUseCase>(
      () => _i104.LoadSupportTicketsUseCase(gh<_i762.SupportRepository>()),
    );
    gh.lazySingleton<_i173.LoadTicketThreadUseCase>(
      () => _i173.LoadTicketThreadUseCase(gh<_i762.SupportRepository>()),
    );
    gh.lazySingleton<_i612.SendTicketMessageUseCase>(
      () => _i612.SendTicketMessageUseCase(gh<_i762.SupportRepository>()),
    );
    gh.lazySingleton<_i483.SubmitTitleRequestUseCase>(
      () => _i483.SubmitTitleRequestUseCase(gh<_i762.SupportRepository>()),
    );
    gh.lazySingleton<_i68.ReelsRepository>(
      () => _i1070.ReelsRepositoryImpl(gh<_i876.ReelsRemoteDataSource>()),
    );
    gh.lazySingleton<_i86.ContentUpdatesRepository>(
      () => _i67.ContentUpdatesRepositoryImpl(
        gh<_i185.ContentUpdatesRemoteDataSource>(),
      ),
    );
    gh.factory<_i891.ActorsCubit>(
      () => _i891.ActorsCubit(
        gh<_i906.LoadActorsUseCase>(),
        gh<_i720.ToggleFollowedActorUseCase>(),
      ),
    );
    gh.lazySingleton<_i276.LoadHomeFeedUseCase>(
      () => _i276.LoadHomeFeedUseCase(gh<_i541.HomeRepository>()),
    );
    gh.lazySingleton<_i866.LoadSiteGenresUseCase>(
      () => _i866.LoadSiteGenresUseCase(gh<_i541.HomeRepository>()),
    );
    gh.lazySingleton<_i623.FetchTvHomeUseCase>(
      () => _i623.FetchTvHomeUseCase(gh<_i1023.TvCatalogRepository>()),
    );
    gh.lazySingleton<_i942.FetchTvTitlesUseCase>(
      () => _i942.FetchTvTitlesUseCase(gh<_i1023.TvCatalogRepository>()),
    );
    gh.lazySingleton<_i664.LoadTvGenresUseCase>(
      () => _i664.LoadTvGenresUseCase(gh<_i1023.TvCatalogRepository>()),
    );
    gh.factory<_i878.SupportCubit>(
      () => _i878.SupportCubit(
        gh<_i716.IsSupportLoggedInUseCase>(),
        gh<_i104.LoadSupportTicketsUseCase>(),
      ),
    );
    gh.lazySingleton<_i689.DeviceLinkRepository>(
      () => _i241.DeviceLinkRepositoryImpl(
        gh<_i417.DeviceLinkRemoteDataSource>(),
      ),
    );
    gh.factory<_i768.GenreArchiveCubit>(
      () => _i768.GenreArchiveCubit(gh<_i260.LoadGenreArchiveUseCase>()),
    );
    gh.lazySingleton<_i831.DetailRepository>(
      () => _i540.DetailRepositoryImpl(gh<_i365.DetailRemoteDataSource>()),
    );
    gh.lazySingleton<_i682.SplashRepository>(
      () => _i554.SplashRepositoryImpl(gh<_i220.SplashRemoteDataSource>()),
    );
    gh.lazySingleton<_i689.ApproveDeviceLoginUseCase>(
      () => _i689.ApproveDeviceLoginUseCase(gh<_i689.DeviceLinkRepository>()),
    );
    gh.lazySingleton<_i726.CheckDeviceLinkLoginUseCase>(
      () => _i726.CheckDeviceLinkLoginUseCase(gh<_i689.DeviceLinkRepository>()),
    );
    gh.factory<_i461.DeviceLinkCubit>(
      () => _i461.DeviceLinkCubit(
        gh<_i726.CheckDeviceLinkLoginUseCase>(),
        gh<_i689.ApproveDeviceLoginUseCase>(),
      ),
    );
    gh.lazySingleton<_i585.AdsConfigRepository>(
      () =>
          _i760.AdsConfigRepositoryImpl(gh<_i841.AdsConfigRemoteDataSource>()),
    );
    gh.lazySingleton<_i334.ReleaseCalendarRepository>(
      () => _i364.ReleaseCalendarRepositoryImpl(
        gh<_i759.ReleaseCalendarRemoteDataSource>(),
      ),
    );
    gh.factory<_i126.AuthCubit>(
      () => _i126.AuthCubit(
        gh<_i188.LoginUseCase>(),
        gh<_i941.RegisterUseCase>(),
        gh<_i432.StartSmsUseCase>(),
        gh<_i365.VerifySmsUseCase>(),
      ),
    );
    gh.factory<_i759.TvCatalogCubit>(
      () => _i759.TvCatalogCubit(
        gh<_i623.FetchTvHomeUseCase>(),
        gh<_i942.FetchTvTitlesUseCase>(),
        gh<_i664.LoadTvGenresUseCase>(),
        gh<_i460.SharedPreferences>(),
      ),
    );
    gh.lazySingleton<_i417.LoadContentUpdatesUseCase>(
      () =>
          _i417.LoadContentUpdatesUseCase(gh<_i86.ContentUpdatesRepository>()),
    );
    gh.lazySingleton<_i535.SearchRepository>(
      () => _i1017.SearchRepositoryImpl(gh<_i879.SearchRemoteDataSource>()),
    );
    gh.factory<_i290.ActorTitlesCubit>(
      () => _i290.ActorTitlesCubit(gh<_i1064.LoadActorTitlesUseCase>()),
    );
    gh.lazySingleton<_i1057.AddWatchlistItemUseCase>(
      () => _i1057.AddWatchlistItemUseCase(gh<_i132.WatchlistRepository>()),
    );
    gh.lazySingleton<_i642.LoadWatchlistUseCase>(
      () => _i642.LoadWatchlistUseCase(gh<_i132.WatchlistRepository>()),
    );
    gh.lazySingleton<_i444.RemoveWatchlistItemUseCase>(
      () => _i444.RemoveWatchlistItemUseCase(gh<_i132.WatchlistRepository>()),
    );
    gh.lazySingleton<_i133.SyncRepository>(
      () => _i91.SyncRepositoryImpl(
        gh<_i445.SyncRemoteDataSource>(),
        gh<_i105.WatchlistLocalDataSource>(),
        gh<_i665.HistoryLocalDataSource>(),
        gh<_i460.SharedPreferences>(),
      ),
    );
    gh.lazySingleton<_i704.FetchSearchPageUseCase>(
      () => _i704.FetchSearchPageUseCase(gh<_i535.SearchRepository>()),
    );
    gh.factory<_i494.TitleRequestCubit>(
      () => _i494.TitleRequestCubit(gh<_i483.SubmitTitleRequestUseCase>()),
    );
    gh.lazySingleton<_i509.LoadReleaseCalendarUseCase>(
      () => _i509.LoadReleaseCalendarUseCase(
        gh<_i334.ReleaseCalendarRepository>(),
      ),
    );
    gh.factory<_i94.SearchCubit>(
      () => _i94.SearchCubit(
        gh<_i704.FetchSearchPageUseCase>(),
        gh<_i500.LoadSearchHistoryUseCase>(),
        gh<_i236.SaveSearchHistoryUseCase>(),
      ),
    );
    gh.factory<_i640.TicketThreadCubit>(
      () => _i640.TicketThreadCubit(
        gh<_i173.LoadTicketThreadUseCase>(),
        gh<_i612.SendTicketMessageUseCase>(),
      ),
    );
    gh.factory<_i709.HomeCubit>(
      () => _i709.HomeCubit(
        gh<_i276.LoadHomeFeedUseCase>(),
        gh<_i866.LoadSiteGenresUseCase>(),
      ),
    );
    gh.factory<_i506.NewTicketCubit>(
      () => _i506.NewTicketCubit(gh<_i379.CreateSupportTicketUseCase>()),
    );
    gh.factory<_i844.ContentUpdatesCubit>(
      () => _i844.ContentUpdatesCubit(gh<_i417.LoadContentUpdatesUseCase>()),
    );
    gh.lazySingleton<_i718.FetchBrowsePageUseCase>(
      () => _i718.FetchBrowsePageUseCase(gh<_i767.BrowseRepository>()),
    );
    gh.lazySingleton<_i144.LoadBrowseGenresUseCase>(
      () => _i144.LoadBrowseGenresUseCase(gh<_i767.BrowseRepository>()),
    );
    gh.lazySingleton<_i1056.LoadReelsUseCase>(
      () => _i1056.LoadReelsUseCase(gh<_i68.ReelsRepository>()),
    );
    gh.lazySingleton<_i87.ResolveSplashUseCase>(
      () => _i87.ResolveSplashUseCase(gh<_i682.SplashRepository>()),
    );
    gh.factory<_i492.WatchlistCubit>(
      () => _i492.WatchlistCubit(
        gh<_i642.LoadWatchlistUseCase>(),
        gh<_i444.RemoveWatchlistItemUseCase>(),
      ),
    );
    gh.lazySingleton<_i705.LoadAdsConfigUseCase>(
      () => _i705.LoadAdsConfigUseCase(gh<_i585.AdsConfigRepository>()),
    );
    gh.lazySingleton<_i305.AdsConfigService>(
      () => adsConfigModule.adsConfigService(
        gh<_i705.LoadAdsConfigUseCase>(),
        gh<_i3.AuthStorage>(),
        gh<_i460.SharedPreferences>(),
      ),
    );
    gh.factory<_i287.ReelsCubit>(
      () => _i287.ReelsCubit(
        gh<_i1056.LoadReelsUseCase>(),
        gh<_i460.SharedPreferences>(),
        gh<_i1057.AddWatchlistItemUseCase>(),
        gh<_i444.RemoveWatchlistItemUseCase>(),
      ),
    );
    gh.lazySingleton<_i195.LoadDetailUseCase>(
      () => _i195.LoadDetailUseCase(gh<_i831.DetailRepository>()),
    );
    gh.lazySingleton<_i424.LoadLocalSavedCountUseCase>(
      () => _i424.LoadLocalSavedCountUseCase(gh<_i133.SyncRepository>()),
    );
    gh.lazySingleton<_i645.SaveProgressUseCase>(
      () => _i645.SaveProgressUseCase(gh<_i133.SyncRepository>()),
    );
    gh.lazySingleton<_i181.SyncProgressUseCase>(
      () => _i181.SyncProgressUseCase(gh<_i133.SyncRepository>()),
    );
    gh.lazySingleton<_i121.SyncWatchlistUseCase>(
      () => _i121.SyncWatchlistUseCase(gh<_i133.SyncRepository>()),
    );
    gh.factory<_i968.PlayerCubit>(
      () => _i968.PlayerCubit(gh<_i645.SaveProgressUseCase>()),
    );
    gh.factory<_i105.SplashCubit>(
      () => _i105.SplashCubit(gh<_i87.ResolveSplashUseCase>()),
    );
    gh.factory<_i421.SyncCubit>(
      () => _i421.SyncCubit(
        gh<_i424.LoadLocalSavedCountUseCase>(),
        gh<_i121.SyncWatchlistUseCase>(),
        gh<_i181.SyncProgressUseCase>(),
      ),
    );
    gh.factory<_i321.BrowseCubit>(
      () => _i321.BrowseCubit(
        gh<_i718.FetchBrowsePageUseCase>(),
        gh<_i144.LoadBrowseGenresUseCase>(),
        gh<_i460.SharedPreferences>(),
        gh<_i1057.AddWatchlistItemUseCase>(),
        gh<_i444.RemoveWatchlistItemUseCase>(),
      ),
    );
    gh.factory<_i406.ReleaseCalendarCubit>(
      () => _i406.ReleaseCalendarCubit(gh<_i509.LoadReleaseCalendarUseCase>()),
    );
    gh.factory<_i353.DetailCubit>(
      () => _i353.DetailCubit(
        gh<_i195.LoadDetailUseCase>(),
        gh<_i378.DownloadRepository>(),
        gh<_i205.WatchlistRemoteDataSource>(),
        gh<_i460.SharedPreferences>(),
        gh<_i277.ApiClient>(),
      ),
    );
    return this;
  }
}

class _$RegisterModule extends _i291.RegisterModule {}

class _$AdsConfigModule extends _i312.AdsConfigModule {}
