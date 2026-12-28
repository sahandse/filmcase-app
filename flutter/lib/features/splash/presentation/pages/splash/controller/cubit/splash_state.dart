import 'package:equatable/equatable.dart';

/// وضعیت صفحه شروع برنامه.
class SplashState extends Equatable {
  const SplashState({
    this.error,
    this.updateRequired = false,
    this.updateUrl,
    this.ready = false,
  });

  final String? error;
  final bool updateRequired;
  final String? updateUrl;
  final bool ready;

  SplashState copyWith({
    String? error,
    bool clearError = false,
    bool? updateRequired,
    String? updateUrl,
    bool clearUpdateUrl = false,
    bool? ready,
  }) {
    return SplashState(
      error: clearError ? null : (error ?? this.error),
      updateRequired: updateRequired ?? this.updateRequired,
      updateUrl: clearUpdateUrl ? null : (updateUrl ?? this.updateUrl),
      ready: ready ?? this.ready,
    );
  }

  @override
  List<Object?> get props => [error, updateRequired, updateUrl, ready];
}
