import 'package:filmcase/features/auth/domain/repository/auth_repository.dart';
import 'package:injectable/injectable.dart';

/// شروع ورود با پیامک و دریافت کد آزمایشی.
@lazySingleton
class StartSmsUseCase {
  StartSmsUseCase(this._repository);

  final AuthRepository _repository;

  Future<SmsStart> call(String phone) => _repository.startSms(phone);
}
