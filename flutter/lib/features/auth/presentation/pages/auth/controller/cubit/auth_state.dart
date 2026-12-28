import 'package:equatable/equatable.dart';

/// وضعیت صفحه احراز هویت.
class AuthState extends Equatable {
  const AuthState({
    this.isLogin = true,
    this.smsMode = false,
    this.loading = false,
    this.smsLoading = false,
    this.smsSent = false,
    this.error,
    this.smsError,
    this.smsFallbackCode,
    this.obscure = true,
    this.birthdate,
  });

  final bool isLogin;
  final bool smsMode;
  final bool loading;
  final bool smsLoading;
  final bool smsSent;
  final String? error;
  final String? smsError;
  final String? smsFallbackCode;
  final bool obscure;
  final String? birthdate;

  AuthState copyWith({
    bool? isLogin,
    bool? smsMode,
    bool? loading,
    bool? smsLoading,
    bool? smsSent,
    String? error,
    bool clearError = false,
    String? smsError,
    bool clearSmsError = false,
    String? smsFallbackCode,
    bool clearSmsFallbackCode = false,
    bool? obscure,
    String? birthdate,
    bool clearBirthdate = false,
  }) {
    return AuthState(
      isLogin: isLogin ?? this.isLogin,
      smsMode: smsMode ?? this.smsMode,
      loading: loading ?? this.loading,
      smsLoading: smsLoading ?? this.smsLoading,
      smsSent: smsSent ?? this.smsSent,
      error: clearError ? null : (error ?? this.error),
      smsError: clearSmsError ? null : (smsError ?? this.smsError),
      smsFallbackCode: clearSmsFallbackCode ? null : (smsFallbackCode ?? this.smsFallbackCode),
      obscure: obscure ?? this.obscure,
      birthdate: clearBirthdate ? null : (birthdate ?? this.birthdate),
    );
  }

  @override
  List<Object?> get props => [isLogin, smsMode, loading, smsLoading, smsSent, error, smsError, smsFallbackCode, obscure, birthdate];
}
