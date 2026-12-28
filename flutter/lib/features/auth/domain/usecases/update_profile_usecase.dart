import 'package:filmcase/features/auth/domain/entities/auth_user.dart';
import 'package:filmcase/features/auth/domain/repository/auth_repository.dart';
import 'package:injectable/injectable.dart';

/// به‌روزرسانی پروفایل کاربر.
@lazySingleton
class UpdateProfileUseCase {
  UpdateProfileUseCase(this._repository);

  final AuthRepository _repository;

  Future<AuthUser> call({String? name, String? birthdate, bool clearBirthdate = false}) =>
      _repository.updateProfile(name: name, birthdate: birthdate, clearBirthdate: clearBirthdate);
}
