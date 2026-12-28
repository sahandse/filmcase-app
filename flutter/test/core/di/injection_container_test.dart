import 'package:filmcase/core/api/api_client.dart';
import 'package:filmcase/core/di/injection_container.dart';
import 'package:filmcase/core/storage/auth_storage.dart';
import 'package:filmcase/features/auth/domain/repository/auth_repository.dart';
import 'package:filmcase/features/downloads/download_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await sl.reset();
    await configureDependencies();
  });

  tearDown(() async {
    await sl.reset();
  });

  test('DI graph resolves every registered dependency', () {
    expect(sl<AuthStorage>(), isA<AuthStorage>());
    expect(sl<ApiClient>(), isA<ApiClient>());
    expect(sl<AuthRepository>(), isA<AuthRepository>());
    expect(sl<DownloadRepository>(), isA<DownloadRepository>());
  });

  test('lazy singletons return the same instance', () {
    expect(identical(sl<ApiClient>(), sl<ApiClient>()), isTrue);
    expect(identical(sl<AuthRepository>(), sl<AuthRepository>()), isTrue);
  });
}
