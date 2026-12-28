import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/features/settings/domain/usecases/load_release_config_usecase.dart';
import 'package:filmcase/features/settings/presentation/pages/settings/controller/cubit/settings_cubit.dart';
import 'package:filmcase/features/settings/presentation/pages/settings/controller/cubit/settings_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockLoadReleaseConfigUseCase extends Mock implements LoadReleaseConfigUseCase {}

class MockSharedPreferences extends Mock implements SharedPreferences {}

void main() {
  late MockLoadReleaseConfigUseCase loadConfig;
  late MockSharedPreferences prefs;
  late SettingsCubit cubit;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    loadConfig = MockLoadReleaseConfigUseCase();
    prefs = MockSharedPreferences();
    when(() => prefs.getString('filmcase_default_quality')).thenReturn(null);
    when(() => prefs.getBool('filmcase_wifi_only')).thenReturn(null);
    when(() => prefs.getStringList('filmcase_saved_titles')).thenReturn(const <String>[]);
    when(() => prefs.setString(any(), any())).thenAnswer((_) async => true);
    when(() => prefs.setBool(any(), any())).thenAnswer((_) async => true);
    cubit = SettingsCubit(prefs, loadConfig);
  });

  tearDown(() async {
    await cubit.close();
  });

  test('load sets loading false', () async {
    await cubit.load();
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.notifications, isTrue);
    expect(cubit.state.quality, 'ask');
    expect(cubit.state.wifiOnly, isFalse);
  });

  test('loadConfig success sets config', () async {
    final config = AppConfig(latestVersion: '9.9.9');
    when(() => loadConfig.call()).thenAnswer((_) async => config);
    await cubit.loadConfig();
    expect(cubit.state.config, config);
    expect(cubit.state.configLoading, isFalse);
  });

  test('loadConfig failure keeps config null and resets loading', () async {
    when(() => loadConfig.call()).thenThrow(Exception('network'));
    try {
      await cubit.loadConfig();
    } catch (_) {}
    expect(cubit.state.config, isNull);
    expect(cubit.state.configLoading, isFalse);
  });

  test('setQuality persists and updates state', () async {
    when(() => prefs.setString('filmcase_default_quality', '720')).thenAnswer((_) async => true);
    await cubit.setQuality('720');
    expect(cubit.state.quality, '720');
  });

  test('setWifiOnly persists and updates state', () async {
    when(() => prefs.setBool('filmcase_wifi_only', true)).thenAnswer((_) async => true);
    await cubit.setWifiOnly(true);
    expect(cubit.state.wifiOnly, isTrue);
  });
}
