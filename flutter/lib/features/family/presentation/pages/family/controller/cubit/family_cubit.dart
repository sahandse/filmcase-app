import 'package:filmcase/features/family/domain/usecases/activate_family_mode_usecase.dart';
import 'package:filmcase/features/family/domain/usecases/deactivate_family_mode_usecase.dart';
import 'package:filmcase/features/family/domain/usecases/is_family_mode_enabled_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'family_state.dart';

/// مدیریت وضعیت صفحه کنترل والدین.
@injectable
class FamilyCubit extends Cubit<FamilyState> {
  FamilyCubit(this._isEnabled, this._activate, this._deactivate) : super(const FamilyState());

  final IsFamilyModeEnabledUseCase _isEnabled;
  final ActivateFamilyModeUseCase _activate;
  final DeactivateFamilyModeUseCase _deactivate;

  void init() {
    emit(state.copyWith(active: _isEnabled()));
  }

  void setPin(String value) {
    if (state.busy) return;
    emit(state.copyWith(pin: value));
  }

  void setConfirm(String value) {
    if (state.busy) return;
    emit(state.copyWith(confirm: value));
  }

  void selectField(int index) {
    if (state.busy) return;
    emit(state.copyWith(field: index));
  }

  void typeDigit(String digit) {
    if (state.busy) return;
    if (!state.active && state.field == 0 && state.pin.length >= 6) {
      emit(state.copyWith(field: 1));
    }
    if (state.field == 0 || state.active) {
      if (state.pin.length >= 6) return;
      emit(state.copyWith(pin: state.pin + digit, clearError: true));
    } else {
      if (state.confirm.length >= 6) return;
      emit(state.copyWith(confirm: state.confirm + digit, clearError: true));
    }
  }

  void erase() {
    if (state.busy) return;
    if (state.field == 0 || state.active) {
      if (state.pin.isEmpty) return;
      emit(state.copyWith(pin: state.pin.substring(0, state.pin.length - 1), clearError: true));
      return;
    }
    if (state.confirm.isEmpty) {
      if (!state.active && state.field == 1) emit(state.copyWith(field: 0));
      return;
    }
    emit(state.copyWith(confirm: state.confirm.substring(0, state.confirm.length - 1), clearError: true));
  }

  void toggleField() {
    if (state.busy) return;
    emit(state.copyWith(field: state.field == 0 ? 1 : 0));
  }

  Future<bool> submit() async {
    if (state.busy) return false;
    final active = state.active;
    if (!RegExp(r'^\d{6}$').hasMatch(state.pin) || (!active && state.pin != state.confirm)) {
      emit(state.copyWith(error: 'رمز شش‌رقمی معتبر و تکرار آن را وارد کنید.'));
      return false;
    }
    emit(state.copyWith(busy: true, clearError: true));
    try {
      final ok = active ? await _deactivate(state.pin) : await _activate(state.pin);
      if (isClosed) return false;
      if (ok) {
        emit(state.copyWith(busy: false));
        return true;
      }
      emit(state.copyWith(error: 'رمز یا درخواست معتبر نیست. در صورت تلاش‌های مکرر، بعداً دوباره امتحان کنید.'));
    } catch (_) {
      if (isClosed) return false;
      emit(state.copyWith(error: 'ذخیره تنظیمات امن انجام نشد.'));
    } finally {
      if (!isClosed) emit(state.copyWith(busy: false));
    }
    return false;
  }
}
