import 'package:filmcase/features/auth/domain/entities/auth_user.dart';
import 'package:filmcase/features/auth/domain/repository/auth_repository.dart';
import 'package:injectable/injectable.dart';

/// پذیرش ورود دستگاه از داده‌های خام.
@lazySingleton
class AcceptDeviceLoginUseCase {
  AcceptDeviceLoginUseCase(this._repository);

  final AuthRepository _repository;

  Future<AuthUser> call(String raw) => _repository.acceptDeviceLogin(raw);
}
