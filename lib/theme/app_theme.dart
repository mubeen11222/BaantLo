import 'package:flutter/material.dart';

/// Margalla palette shared by the marketplace and its illustrated headers.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF103E34);
  static const Color primaryDark = Color(0xFF102D26);
  static const Color secondary = Color(0xFF2E7D5B);
  static const Color secondaryDark = Color(0xFF236247);
  static const Color background = Color(0xFFFAF9F4);
  static const Color outerCanvas = Color(0xFFE9EBE3);
  static const Color border = Color(0xFFE5E7DF);
  static const Color accent = Color(0xFFFFBD62);
  static const Color cream = Color(0xFFFFF3D9);
  static const Color muted = Color(0xFF556B64);
  static const Color sand = Color(0xFFEEE9DF);
  static const Color mist = Color(0xFFE3EAE2);
  static const Color distantHills = Color(0xFF82B59A);
  static const Color middleHills = Color(0xFF47967D);
  static const Color nearHills = Color(0xFF22695A);
  static const Color mosqueShade = Color(0xFF98C4AE);
  static const Color mosqueLight = Color(0xFFC7E3CB);
  static const Color accentDark = Color(0xFFE5A352);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color frameBezel = Color(0xFF112A24);

  static Color primaryOpacity(double opacity) =>
      primary.withValues(alpha: opacity);

  static Color secondaryOpacity(double opacity) =>
      secondary.withValues(alpha: opacity);

  static Color accentOpacity(double opacity) =>
      accent.withValues(alpha: opacity);
}

class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondary: AppColors.secondary,
      onSecondary: Colors.white,
      tertiary: AppColors.accent,
      onTertiary: AppColors.primary,
      error: Color(0xFFB3261E),
      onError: Colors.white,
      surface: AppColors.surface,
      onSurface: AppColors.primary,
      outline: AppColors.border,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: 'DM Sans',
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.primary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: TextStyle(
          color: AppColors.primaryOpacity(0.45),
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: AppColors.secondaryOpacity(0.7),
            width: 1.5,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      dividerColor: AppColors.border,
    );
  }
}
