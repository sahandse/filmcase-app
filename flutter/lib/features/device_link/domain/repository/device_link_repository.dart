/// قرارداد ورود آسان با کد دستگاه.
abstract class DeviceLinkRepository {
  Future<bool> isLoggedIn();

  Future<void> approve(String code);
}
