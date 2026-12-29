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
  static const Color onPrimary = Color(0xFF000000);
  static const Color softPrimary = Color(0xFF3A2500);
}

class TvColors {
  static const Color canvas = Color(0xFF181818);
  static const Color surface = Color(0xFF222222);
  static const Color border = Color(0xFF30343E);
  static const Color primary = Color(0xFF4855A3);
  static const Color focus = Color(0xFF5664B5);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color text = Color(0xFFF4F4F6);
  static const Color secondaryText = Color(0xFFB8B8C2);
}

class FilmcaseDesign {
  static const double pageInset = 16;
  static const double cardRadius = 16;
  static const double artworkRadius = 14;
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
        primaryContainer: AppColors.softPrimary,
        onPrimaryContainer: Color(0xFFFFE0BF),
        secondary: AppColors.primary,
        tertiary: AppColors.rating,
        surfaceContainerHighest: Color(0xFF2A2A2A),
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
          fontSize: 21,
          fontWeight: FontWeight.w800,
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
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        hintStyle: const TextStyle(color: AppColors.muted, fontSize: 14),
        labelStyle: const TextStyle(color: AppColors.muted, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.border, width: 0.8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          disabledBackgroundColor: const Color(0xFF3A3A3A),
          disabledForegroundColor: const Color(0xFF8A8A8A),
          elevation: 0,
          minimumSize: const Size(0, FilmcaseDesign.controlSize),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 14, fontWeight: FontWeight.w800),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.onSurface,
          side: const BorderSide(color: Color(0xFF454545), width: 1),
          minimumSize: const Size(0, FilmcaseDesign.controlSize),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.primary,
        checkmarkColor: AppColors.onPrimary,
        secondaryLabelStyle: const TextStyle(color: AppColors.onPrimary, fontWeight: FontWeight.w800),
        side: const BorderSide(color: AppColors.border, width: 0.8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        labelStyle: const TextStyle(color: AppColors.onSurface, fontSize: 12, fontWeight: FontWeight.w600),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 450),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        textStyle: const TextStyle(color: AppColors.onSurface, fontSize: 12),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF151515),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 72,
        indicatorColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 11,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            color: selected ? AppColors.primary : AppColors.muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 25,
            color: selected ? AppColors.primary : AppColors.muted,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surface,
        contentTextStyle: const TextStyle(fontFamily: 'Vazirmatn', color: AppColors.onSurface),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FilmcaseDesign.cardRadius),
          side: const BorderSide(color: AppColors.border, width: 0.8),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(FilmcaseDesign.controlSize, FilmcaseDesign.controlSize)),
      ),
      textTheme: base.textTheme.apply(
        fontFamily: 'Vazirmatn',
        bodyColor: AppColors.onSurface,
        displayColor: AppColors.onSurface,
      ),
    );
  }

  static ThemeData light() {
    return ThemeData(useMaterial3: true, brightness: Brightness.light, fontFamily: 'Vazirmatn').copyWith(
      colorScheme: const ColorScheme.light(primary: AppColors.primary, onPrimary: AppColors.onPrimary),
    );
  }
}

class TvTheme {
  static ThemeData dark() {
    final base = ThemeData(useMaterial3: true, brightness: Brightness.dark, fontFamily: 'Vazirmatn');
    return base.copyWith(
      colorScheme: const ColorScheme.dark(
        primary: TvColors.primary,
        onPrimary: TvColors.onPrimary,
        primaryContainer: Color(0xFF1E2540),
        onPrimaryContainer: Color(0xFFD6DCFF),
        secondary: TvColors.focus,
        tertiary: AppColors.rating,
        surfaceContainerHighest: Color(0xFF2A2F3A),
        onSurfaceVariant: TvColors.secondaryText,
        error: Color(0xFFFF5252),
        surface: TvColors.surface,
        onSurface: TvColors.text,
        outline: TvColors.border,
      ),
      scaffoldBackgroundColor: TvColors.canvas,
      dividerColor: TvColors.border,
      dividerTheme: const DividerThemeData(color: TvColors.border, thickness: 0.7, space: 1),
      appBarTheme: const AppBarTheme(
        backgroundColor: TvColors.canvas,
        foregroundColor: TvColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Vazirmatn',
          color: TvColors.text,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: TvColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: TvColors.border, width: 0.8),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: TvColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        hintStyle: const TextStyle(color: TvColors.secondaryText, fontSize: 14),
        labelStyle: const TextStyle(color: TvColors.secondaryText, fontSize: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: TvColors.border, width: 0.8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: TvColors.focus, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: TvColors.primary,
          foregroundColor: TvColors.onPrimary,
          disabledBackgroundColor: const Color(0xFF3A3A3A),
          disabledForegroundColor: const Color(0xFF8A8A8A),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 15, fontWeight: FontWeight.w800),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: TvColors.text,
          side: const BorderSide(color: Color(0xFF4A4F5E), width: 1),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: TvColors.focus,
          textStyle: const TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: TvColors.surface,
        selectedColor: TvColors.primary,
        checkmarkColor: TvColors.onPrimary,
        secondaryLabelStyle: const TextStyle(color: TvColors.onPrimary, fontWeight: FontWeight.w800),
        side: const BorderSide(color: TvColors.border, width: 0.8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        labelStyle: const TextStyle(color: TvColors.text, fontSize: 13, fontWeight: FontWeight.w600),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: TvColors.surface,
        contentTextStyle: const TextStyle(fontFamily: 'Vazirmatn', color: TvColors.text),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: TvColors.border, width: 0.8),
        ),
      ),
      textTheme: base.textTheme.apply(
        fontFamily: 'Vazirmatn',
        bodyColor: TvColors.text,
        displayColor: TvColors.text,
      ),
    );
  }

  static ThemeData light() {
    return ThemeData(useMaterial3: true, brightness: Brightness.light, fontFamily: 'Vazirmatn').copyWith(
      colorScheme: const ColorScheme.light(primary: TvColors.primary),
    );
  }
}
