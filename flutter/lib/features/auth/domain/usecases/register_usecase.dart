import 'package:filmcase/features/auth/domain/entities/auth_user.dart';
import 'package:filmcase/features/auth/domain/repository/auth_repository.dart';
import 'package:injectable/injectable.dart';

/// ثبت‌نام با ایمیل و رمز عبور.
@lazySingleton
class RegisterUseCase {
  RegisterUseCase(this._repository);

  final AuthRepository _repository;

  Future<AuthUser> call(String name, String email, String password, {String? birthdate}) =>
      _repository.register(name, email, password, birthdate: birthdate);
}
