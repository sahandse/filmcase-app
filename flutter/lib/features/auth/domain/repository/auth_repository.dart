import 'package:filmcase/features/auth/domain/entities/auth_user.dart';

/// قرارداد احراز هویت و مدیریت حساب کاربری.
abstract class AuthRepository {
  Future<String?> token();
  Future<bool> isLoggedIn();

  Future<AuthUser> login(String email, String password);
  Future<AuthUser> loginWithGoogle(String idToken);
  Future<AuthUser> loginWithTelegram(Map<String, dynamic> data);
  Future<String> startSms(String phone);
  Future<AuthUser> verifySms(String phone, String code);
  Future<AuthUser> register(String name, String email, String password, {String? birthdate});
  Future<AuthUser> acceptDeviceLogin(String raw);
  Future<AuthUser> updateProfile({String? name, String? birthdate, bool clearBirthdate = false});
  Future<void> saveBirthdate(String? isoDate);
  Future<void> logout();
  Future<AuthUser?> me();
}
