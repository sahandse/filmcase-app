import 'package:filmcase/features/auth/domain/entities/auth_user.dart';
import 'package:filmcase/features/auth/domain/repository/auth_repository.dart';
import 'package:injectable/injectable.dart';

/// تأیید کد پیامکی و ورود.
@lazySingleton
class VerifySmsUseCase {
  VerifySmsUseCase(this._repository);

  final AuthRepository _repository;

  Future<AuthUser> call(String phone, String code) => _repository.verifySms(phone, code);
}
