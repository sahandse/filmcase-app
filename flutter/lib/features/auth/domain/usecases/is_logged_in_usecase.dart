import 'package:filmcase/features/auth/domain/repository/auth_repository.dart';
import 'package:injectable/injectable.dart';

/// بررسی وضعیت ورود کاربر.
@lazySingleton
class IsLoggedInUseCase {
  IsLoggedInUseCase(this._repository);

  final AuthRepository _repository;

  Future<bool> call() => _repository.isLoggedIn();
}
