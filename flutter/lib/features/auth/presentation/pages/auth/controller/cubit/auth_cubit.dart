import 'package:filmcase/features/auth/domain/usecases/login_usecase.dart';
import 'package:filmcase/features/auth/domain/usecases/register_usecase.dart';
import 'package:filmcase/features/auth/domain/usecases/start_sms_usecase.dart';
import 'package:filmcase/features/auth/domain/usecases/verify_sms_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'package:filmcase/features/auth/domain/repository/auth_repository.dart';

import 'auth_state.dart';

/// مدیریت وضعیت صفحه احراز هویت.
@injectable
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._login, this._register, this._startSms, this._verifySms)
      : super(const AuthState());

  final LoginUseCase _login;
  final RegisterUseCase _register;
  final StartSmsUseCase _startSms;
  final VerifySmsUseCase _verifySms;

  void setIsLogin(bool value) {
    emit(state.copyWith(isLogin: value, clearError: true));
  }

  void toggleSmsMode() {
    emit(state.copyWith(smsMode: !state.smsMode, clearSmsError: true, smsSent: false, clearSmsFallbackCode: true));
  }

  void setObscure(bool value) => emit(state.copyWith(obscure: value));

  void setBirthdate(String? value) => emit(state.copyWith(birthdate: value));

  Future<bool> submit({
    required String email,
    required String password,
    String? name,
    String? confirm,
  }) async {
    if (state.loading) return false;
    emit(state.copyWith(loading: true, clearError: true));
    try {
      if (state.isLogin) {
        await _login(email.trim(), password);
      } else {
        await _register(name?.trim() ?? '', email.trim(), password, birthdate: state.birthdate);
      }
      if (isClosed) return false;
      emit(state.copyWith(loading: false));
      return true;
    } catch (e) {
      if (isClosed) return false;
      emit(state.copyWith(loading: false, error: e.toString().replaceFirst('Exception: ', '')));
      return false;
    }
  }

  Future<void> sendSms(String phone) async {
    final value = phone.trim();
    if (value.isEmpty) {
      emit(state.copyWith(smsError: 'شماره تلفن را وارد کنید'));
      return;
    }
    if (state.smsLoading) return;
    emit(state.copyWith(smsLoading: true, clearSmsError: true, clearSmsFallbackCode: true));
    try {
      final result = await _startSms(value);
      final fallback = result.fallbackCode.trim();
      if (isClosed) return;
      // If the code was actually delivered by SMS, let the user type it. Otherwise,
      // show the development fallback code and guide the user accordingly.
      if (result.delivered || fallback.isNotEmpty) {
        emit(state.copyWith(
          smsLoading: false,
          smsSent: true,
          smsFallbackCode: fallback.isNotEmpty ? fallback : null,
        ));
      } else {
        emit(state.copyWith(
          smsLoading: false,
          smsError: 'کد پیامک ارسال نشد؛ شماره را بررسی کنید و دوباره تلاش کنید.',
        ));
      }
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(smsLoading: false, smsError: e.toString().replaceFirst('Exception: ', '')));
    }
  }

  Future<bool> verifySms(String phone, String code) async {
    if (state.smsLoading) return false;
    emit(state.copyWith(smsLoading: true, clearSmsError: true));
    try {
      await _verifySms(phone.trim(), code.trim());
      if (isClosed) return false;
      emit(state.copyWith(smsLoading: false));
      return true;
    } catch (e) {
      if (isClosed) return false;
      emit(state.copyWith(smsLoading: false, smsError: e.toString().replaceFirst('Exception: ', '')));
      return false;
    }
  }
}
