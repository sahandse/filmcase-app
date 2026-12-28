import 'package:filmcase/core/notifications/new_episodes_notifier.dart';
import 'package:filmcase/features/settings/domain/usecases/load_release_config_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'settings_state.dart';

/// Cubit for the settings screen.
@injectable
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this._prefs, this._loadConfig) : super(const SettingsState());

  final SharedPreferences _prefs;
  final LoadReleaseConfigUseCase _loadConfig;

  static const _qualityKey = 'filmcase_default_quality';
  static const _wifiKey = 'filmcase_wifi_only';

  Future<void> load() async {
    final v = await NewEpisodesNotifier.isEnabled();
    final quality = _prefs.getString(_qualityKey) ?? 'ask';
    emit(state.copyWith(
      notifications: v,
      wifiOnly: _prefs.getBool(_wifiKey) ?? false,
      quality: SettingsState.qualities.containsKey(quality) ? quality : 'ask',
      loading: false,
    ));
  }

  Future<void> loadConfig() async {
    if (state.configLoading) return;
    emit(state.copyWith(configLoading: true));
    try {
      final value = await _loadConfig();
      emit(state.copyWith(config: value, configLoading: false));
    } catch (_) {
      emit(state.copyWith(configLoading: false));
      rethrow;
    }
  }

  Future<void> toggleNotifications(bool value) async {
    await NewEpisodesNotifier.setEnabled(value);
    emit(state.copyWith(notifications: value));
  }

  Future<void> setQuality(String value) async {
    if (await _prefs.setString(_qualityKey, value)) {
      emit(state.copyWith(quality: value));
    }
  }

  Future<void> setWifiOnly(bool value) async {
    if (await _prefs.setBool(_wifiKey, value)) {
      emit(state.copyWith(wifiOnly: value));
    }
  }
}
