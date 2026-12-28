import 'package:injectable/injectable.dart';

import '../repository/family_lock_repository.dart';

/// فعال‌سازی حالت کودک با رمز والدین.
@lazySingleton
class ActivateFamilyModeUseCase {
  ActivateFamilyModeUseCase(this._repository);

  final FamilyLockRepository _repository;

  Future<bool> call(String pin) => _repository.activate(pin);
}
