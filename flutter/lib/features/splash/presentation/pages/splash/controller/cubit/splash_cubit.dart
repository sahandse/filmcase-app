import 'package:filmcase/features/splash/domain/usecases/resolve_splash_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'splash_state.dart';

/// مدیریت وضعیت صفحه شروع برنامه.
@injectable
class SplashCubit extends Cubit<SplashState> {
  SplashCubit(this._resolve) : super(const SplashState());

  final ResolveSplashUseCase _resolve;

  Future<void> bootstrap() async {
    emit(state.copyWith(
      clearError: true,
      updateRequired: false,
      clearUpdateUrl: true,
      ready: false,
    ));
    try {
      final result = await _resolve();
      if (isClosed) return;
      if (result.isReady) {
        emit(state.copyWith(ready: true));
        return;
      }
      emit(state.copyWith(
        updateRequired: true,
        error: result.message,
        updateUrl: result.updateUrl,
      ));
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(error: 'خطا در دریافت تنظیمات اپلیکیشن'));
    }
  }
}
