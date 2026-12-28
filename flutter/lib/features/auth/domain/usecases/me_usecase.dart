import 'package:filmcase/features/auth/domain/entities/auth_user.dart';
import 'package:filmcase/features/auth/domain/repository/auth_repository.dart';
import 'package:injectable/injectable.dart';

/// دریافت اطلاعات کاربر جاری.
@lazySingleton
class MeUseCase {
  MeUseCase(this._repository);

  final AuthRepository _repository;

  Future<AuthUser?> call() => _repository.me();
}
