import 'package:filmcase/features/auth/domain/entities/auth_user.dart';
import 'package:filmcase/features/auth/domain/repository/auth_repository.dart';
import 'package:injectable/injectable.dart';

/// ورود با توکن گوگل.
@lazySingleton
class LoginWithGoogleUseCase {
  LoginWithGoogleUseCase(this._repository);

  final AuthRepository _repository;

  Future<AuthUser> call(String idToken) => _repository.loginWithGoogle(idToken);
}
