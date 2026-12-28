import 'package:filmcase/features/device_link/domain/usecases/approve_device_login_usecase.dart';
import 'package:filmcase/features/device_link/domain/usecases/check_device_link_login_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'device_link_state.dart';

/// مدیریت وضعیت صفحه ورود آسان.
@injectable
class DeviceLinkCubit extends Cubit<DeviceLinkState> {
  DeviceLinkCubit(this._isLoggedIn, this._approve)
      : super(const DeviceLinkState());

  final CheckDeviceLinkLoginUseCase _isLoggedIn;
  final ApproveDeviceLoginUseCase _approve;

  Future<void> checkLogin() async {
    final logged = await _isLoggedIn();
    if (isClosed) return;
    emit(state.copyWith(loggedIn: logged, checking: false));
  }

  Future<void> recheckAfterAuth() async {
    emit(state.copyWith(checking: true));
    await checkLogin();
  }

  void showMessage(String message) {
    emit(state.copyWith(message: message));
  }

  Future<void> approve(String code) async {
    if (state.busy || state.done) return;
    emit(state.copyWith(busy: true, clearMessage: true));
    try {
      await _approve(code);
      if (isClosed) return;
      emit(state.copyWith(
        done: true,
        message: 'ورود تأیید شد. به وب‌سایت یا تلویزیون برگردید.',
      ));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(message: e.toString().replaceFirst('Exception: ', '')));
    } finally {
      if (!isClosed) emit(state.copyWith(busy: false));
    }
  }
}
