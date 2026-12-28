import 'package:filmcase/core/models/filmcase_models.dart';

/// State for the settings screen.
class SettingsState {
  const SettingsState({
    this.config,
    this.configLoading = false,
    this.notifications = true,
    this.loading = true,
    this.wifiOnly = false,
    this.quality = 'ask',
  });

  final AppConfig? config;
  final bool configLoading;
  final bool notifications;
  final bool loading;
  final bool wifiOnly;
  final String quality;

  static const qualities = {'ask': 'انتخاب هنگام پخش', '480': '480p', '720': '720p', '1080': '1080p', '2160': '4K'};

  SettingsState copyWith({
    AppConfig? config,
    bool clearConfig = false,
    bool? configLoading,
    bool? notifications,
    bool? loading,
    bool? wifiOnly,
    String? quality,
  }) {
    return SettingsState(
      config: clearConfig ? null : (config ?? this.config),
      configLoading: configLoading ?? this.configLoading,
      notifications: notifications ?? this.notifications,
      loading: loading ?? this.loading,
      wifiOnly: wifiOnly ?? this.wifiOnly,
      quality: quality ?? this.quality,
    );
  }
}
