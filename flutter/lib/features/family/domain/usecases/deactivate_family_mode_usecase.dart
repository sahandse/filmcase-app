import 'package:injectable/injectable.dart';

import '../repository/family_lock_repository.dart';

/// غیرفعال‌سازی حالت کودک با رمز والدین.
@lazySingleton
class DeactivateFamilyModeUseCase {
  DeactivateFamilyModeUseCase(this._repository);

  final FamilyLockRepository _repository;

  Future<bool> call(String pin) => _repository.deactivate(pin);
}
