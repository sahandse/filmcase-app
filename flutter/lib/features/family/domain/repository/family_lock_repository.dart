/// قرارداد کنترل والدین روی همین دستگاه.
abstract class FamilyLockRepository {
  bool get isEnabled;

  Future<bool> activate(String pin);

  Future<bool> deactivate(String pin);
}
