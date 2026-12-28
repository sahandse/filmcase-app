import 'package:filmcase/features/auth/domain/entities/auth_user.dart';
import 'package:filmcase/features/auth/domain/repository/auth_repository.dart';
import 'package:injectable/injectable.dart';

/// ورود با داده‌های تلگرام.
@lazySingleton
class LoginWithTelegramUseCase {
  LoginWithTelegramUseCase(this._repository);

  final AuthRepository _repository;

  Future<AuthUser> call(Map<String, dynamic> data) => _repository.loginWithTelegram(data);
}
