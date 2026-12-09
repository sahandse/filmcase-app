import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFFFF8A00);
  static const Color background = Color(0xFF0C0C0C);
  static const Color surface = Color(0xFF171717);
  static const Color border = Color(0xFF292929);
  static const Color onSurface = Color(0xFFF4F4F6);
  static const Color muted = Color(0xFFAAAAAA);
  static const Color focusBorder = Color(0xFFFF8A00);
  static const Color rating = Color(0xFFF5C518);
  static const Color onPrimary = Colors.black;
}

class FilmcaseDesign {
  static const double pageInset = 16;
  static const double cardRadius = 18;
  static const double artworkRadius = 16;
  static const double controlSize = 48;
  static const double sectionGap = 24;
}

class AppTheme {
  static ThemeData dark() {
    final base = ThemeData(useMaterial3: true, brightness: Brightness.dark, fontFamily: 'Vazirmatn');
    return base.copyWith(
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        primaryContainer: Color(0xFF382000),
        onPrimaryContainer: Color(0xFFFFB45C),
        secondary: Color(0xFFFF8A00),
        tertiary: AppColors.rating,
        surfaceContainerHighest: Color(0xFF202020),
        onSurfaceVariant: Color(0xFFB8B8C2),
        error: Color(0xFFFF5252),
        surface: AppColors.surface,
        onSurface: AppColors.onSurface,
        outline: AppColors.border,
      ),
      scaffoldBackgroundColor: AppColors.background,
      dividerColor: AppColors.border,
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 0.7,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Vazirmatn',
          color: AppColors.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FilmcaseDesign.cardRadius),
          side: const BorderSide(color: AppColors.border, width: 0.8),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        hintStyle: const TextStyle(color: AppColors.muted, fontSize: 14),
        labelStyle: const TextStyle(color: AppColors.muted, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(FilmcaseDesign.cardRadius),
          borderSide: const BorderSide(color: AppColors.border, width: 0.8),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(FilmcaseDesign.cardRadius),
          borderSide: const BorderSide(color: AppColors.border, width: 0.8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(FilmcaseDesign.cardRadius),
          borderSide: const BorderSide(color: AppColors.focusBorder, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.black,
          elevation: 0,
          minimumSize: const Size(0, FilmcaseDesign.controlSize),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(FilmcaseDesign.cardRadius)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.onSurface,
          side: const BorderSide(color: AppColors.border, width: 1),
          minimumSize: const Size(0, FilmcaseDesign.controlSize),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(FilmcaseDesign.cardRadius)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.primary,
        secondaryLabelStyle: const TextStyle(color: Colors.black, fontWeight: FontWeight.w700),
        side: const BorderSide(color: AppColors.border, width: 0.8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        labelStyle: const TextStyle(color: AppColors.onSurface, fontSize: 12),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      ),
      tooltipTheme: TooltipThemeData(waitDuration:const Duration(milliseconds:450),decoration:BoxDecoration(color:AppColors.surface,borderRadius:BorderRadius.circular(8),border:Border.all(color:AppColors.border)),textStyle:const TextStyle(color:AppColors.onSurface,fontSize:12)),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.background,
        elevation: 0,
        height: 70,
        indicatorColor: const Color(0xFF382000),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 11,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? AppColors.primary : AppColors.muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? AppColors.primary : AppColors.muted,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surface,
        contentTextStyle: const TextStyle(color: AppColors.onSurface),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FilmcaseDesign.cardRadius),
          side: const BorderSide(color: AppColors.border, width: 0.8),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(minimumSize: const Size(FilmcaseDesign.controlSize, FilmcaseDesign.controlSize))),
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.onSurface,
        displayColor: AppColors.onSurface,
      ),
    );
  }

  static ThemeData light() {
    return ThemeData(useMaterial3: true, brightness: Brightness.light, fontFamily: 'Vazirmatn').copyWith(
      colorScheme: const ColorScheme.light(primary: AppColors.primary),
    );
  }
}

class _TvColors {
  static const Color primary = Color(0xFF4F63E0);
  static const Color background = Color(0xFF121316);
  static const Color surface = Color(0xFF1A1B20);
  static const Color border = Color(0xFF2B2C34);
  static const Color onSurface = Color(0xFFF4F4F6);
  static const Color muted = Color(0xFF868694);
  static const Color focusBorder = Color(0xFFFFFFFF);
}

class TvTheme {
  static ThemeData dark() {
    final base = ThemeData(useMaterial3: true, brightness: Brightness.dark, fontFamily: 'Vazirmatn');
    return base.copyWith(
      colorScheme: const ColorScheme.dark(
        primary: _TvColors.primary,
        onPrimary: Colors.white,
        primaryContainer: Color(0xFF252B4A),
        onPrimaryContainer: Color(0xFFC8CEFF),
        secondary: Color(0xFF4050C4),
        tertiary: Color(0xFFF5C518),
        surfaceContainerHighest: Color(0xFF24252C),
        onSurfaceVariant: Color(0xFFB8B8C2),
        error: Color(0xFFFF5252),
        surface: _TvColors.surface,
        onSurface: _TvColors.onSurface,
        outline: _TvColors.border,
      ),
      scaffoldBackgroundColor: _TvColors.background,
      dividerColor: _TvColors.border,
      dividerTheme: const DividerThemeData(
        color: _TvColors.border,
        thickness: 0.7,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: _TvColors.background,
        foregroundColor: _TvColors.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Vazirmatn',
          color: _TvColors.onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: _TvColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: _TvColors.border, width: 0.8),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _TvColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        hintStyle: const TextStyle(color: _TvColors.muted, fontSize: 14),
        labelStyle: const TextStyle(color: _TvColors.muted, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _TvColors.border, width: 0.8),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _TvColors.border, width: 0.8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _TvColors.onSurface, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: _TvColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: _TvColors.onSurface,
          side: const BorderSide(color: _TvColors.border, width: 1),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: _TvColors.surface,
        selectedColor: _TvColors.onSurface.withValues(alpha: 0.14),
        side: const BorderSide(color: _TvColors.border, width: 0.8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        labelStyle: const TextStyle(color: _TvColors.onSurface, fontSize: 12),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: _TvColors.background,
        elevation: 0,
        height: 64,
        indicatorColor: _TvColors.onSurface.withValues(alpha: 0.10),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 11,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? _TvColors.onSurface : _TvColors.muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? _TvColors.onSurface : _TvColors.muted,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: _TvColors.surface,
        contentTextStyle: const TextStyle(color: _TvColors.onSurface),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: _TvColors.border, width: 0.8),
        ),
      ),
      textTheme: base.textTheme.apply(
        bodyColor: _TvColors.onSurface,
        displayColor: _TvColors.onSurface,
      ),
    );
  }

  static ThemeData light() {
    return ThemeData(useMaterial3: true, brightness: Brightness.light, fontFamily: 'Vazirmatn').copyWith(
      colorScheme: const ColorScheme.light(primary: _TvColors.primary),
    );
  }
}
