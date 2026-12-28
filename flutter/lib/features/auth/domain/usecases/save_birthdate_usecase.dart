import 'package:filmcase/features/auth/domain/repository/auth_repository.dart';
import 'package:injectable/injectable.dart';

/// ذخیره تاریخ تولد کاربر.
@lazySingleton
class SaveBirthdateUseCase {
  SaveBirthdateUseCase(this._repository);

  final AuthRepository _repository;

  Future<void> call(String? isoDate) => _repository.saveBirthdate(isoDate);
}
