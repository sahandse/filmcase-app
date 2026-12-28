import 'package:filmcase/features/auth/domain/entities/auth_user.dart';
import 'package:filmcase/features/auth/domain/repository/auth_repository.dart';
import 'package:injectable/injectable.dart';

/// ورود با ایمیل و رمز عبور.
@lazySingleton
class LoginUseCase {
  LoginUseCase(this._repository);

  final AuthRepository _repository;

  Future<AuthUser> call(String email, String password) => _repository.login(email, password);
}
