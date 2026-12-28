/// کاربر احراز هویت‌شده فیلم کیس.
class AuthUser {
  AuthUser({required this.id, required this.name, required this.email, this.birthdate});

  final int id;
  final String name;
  final String email;

  /// تاریخ تولد به صورت ISO (yyyy-MM-dd). سرور از آن برای نمایش تبلیغات به بزرگسالان استفاده می‌کند.
  final String? birthdate;

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
        name: (json['name'] ?? '').toString(),
        email: (json['email'] ?? '').toString(),
        birthdate: json['birthdate']?.toString(),
      );
}
