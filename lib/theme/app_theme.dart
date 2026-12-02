import 'package:flutter/material.dart';

class AppTheme {
  // Filmcase: cinema black and orange.
  static const Color background = Color(0xFF090A0C);
  static const Color surface = Color(0xFF141518);
  static const Color surfaceElevated = Color(0xFF202226);
  static const Color primary = Color(0xFFFFA41B); // Filmcase accent
  static const Color primaryDark = Color(0xFFFF8500);
  static const Color accent = Color(0xFFFF6A00);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF9CA3AF);
  static const Color textMuted = Color(0xFF9CA3AF);

  static const Color ratingStar = Color(0xFFF59E0B);
  static const Color badgeDubbed = Color(0xFF10B981);
  static const Color badgeSubtitled = Color(0xFF3B82F6);
  static const Color badgeGlass = Color(0x2AFFFFFF);

  static const String fontFamily = 'Vazirmatn';

  static ThemeData get darkTheme => _theme(Brightness.dark);
  static ThemeData get lightTheme => _theme(Brightness.light);
  static ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(seedColor: primary, brightness: brightness).copyWith(
      primary: dark ? primary : const Color(0xFF8F4300),
      onPrimary: dark ? Colors.black : Colors.white,
      surface: dark ? surface : const Color(0xFFFAF8F5),
      surfaceContainerHighest: dark ? surfaceElevated : const Color(0xFFECE7E1),
      onSurface: dark ? textPrimary : const Color(0xFF191919),
      onSurfaceVariant: dark ? textMuted : const Color(0xFF525252),
    );
    return ThemeData(useMaterial3: true, brightness: brightness,
      fontFamily: fontFamily, colorScheme: scheme,
      scaffoldBackgroundColor: dark ? background : const Color(0xFFFAF8F5),
      appBarTheme: AppBarTheme(backgroundColor: Colors.transparent, elevation: 0,
        centerTitle: false, foregroundColor: scheme.onSurface),
      cardTheme: CardThemeData(color: scheme.surface, elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      inputDecorationTheme: InputDecorationTheme(filled: true,
        fillColor: scheme.surfaceContainerHighest,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
    );
  }
}
