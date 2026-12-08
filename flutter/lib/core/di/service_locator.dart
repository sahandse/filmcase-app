import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../../features/auth/auth_repository.dart';
import '../../features/downloads/download_repository.dart';
import '../storage/auth_storage.dart';

final GetIt sl = GetIt.instance;

Future<void> setupLocator() async {
  final prefs = await SharedPreferences.getInstance();
  sl.registerSingleton<SharedPreferences>(prefs);
  sl.registerSingleton<FlutterSecureStorage>(const FlutterSecureStorage());
  sl.registerSingleton<AuthStorage>(AuthStorage(prefs, sl<FlutterSecureStorage>()));
  sl.registerSingleton<ApiClient>(ApiClient(authStorage: sl<AuthStorage>()));
  sl.registerSingleton<AuthRepository>(AuthRepository(api: sl<ApiClient>(), storage: sl<AuthStorage>()));
  sl.registerSingleton<DownloadRepository>(DownloadRepository(sl<SharedPreferences>()));
}
