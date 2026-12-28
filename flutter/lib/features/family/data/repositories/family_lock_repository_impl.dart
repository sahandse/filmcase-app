import 'package:filmcase/core/family/family_mode.dart';
import 'package:injectable/injectable.dart';

import '../../domain/repository/family_lock_repository.dart';

/// پیاده‌سازی کنترل والدین روی FamilyMode.
@LazySingleton(as: FamilyLockRepository)
class FamilyLockRepositoryImpl implements FamilyLockRepository {
  const FamilyLockRepositoryImpl();

  @override
  bool get isEnabled => FamilyMode.enabled.value;

  @override
  Future<bool> activate(String pin) => FamilyMode.activate(pin);

  @override
  Future<bool> deactivate(String pin) => FamilyMode.deactivate(pin);
}
