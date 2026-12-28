import 'package:injectable/injectable.dart';

/// استخراج کد شش‌رقمی اتصال از محتوای QR یا متن ورودی.
@lazySingleton
class ExtractDeviceCodeUseCase {
  const ExtractDeviceCodeUseCase();

  /// ارقام فارسی و عربی را به لاتین تبدیل و فاصله‌ها را حذف می‌کند.
  String normalize(String value) {
    var s = value;
    const fa = '۰۱۲۳۴۵۶۷۸۹', ar = '٠١٢٣٤٥٦٧٨٩';
    for (var i = 0; i < 10; i++) {
      s = s.replaceAll(fa[i], '$i').replaceAll(ar[i], '$i');
    }
    return s.trim();
  }

  /// Reads the six digit code from the QR content. Accepts the approve URL
  /// (`...?code=123456`) or a plain six digit code.
  String? call(String raw) {
    final text = normalize(raw);
    final match = RegExp(r'[?&/]code=(\d{6})').firstMatch(text) ??
        RegExp(r'^(\d{6})$').firstMatch(text);
    return match?.group(1);
  }
}
