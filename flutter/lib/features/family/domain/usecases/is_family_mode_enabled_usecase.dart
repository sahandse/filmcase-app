import 'package:injectable/injectable.dart';

import '../repository/family_lock_repository.dart';

/// بررسی فعال بودن حالت کودک.
@lazySingleton
class IsFamilyModeEnabledUseCase {
  IsFamilyModeEnabledUseCase(this._repository);

  final FamilyLockRepository _repository;

  bool call() => _repository.isEnabled;
}
