import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static const Color primaryColor = AppColors.accent;
  static const Color secondaryColor = AppColors.accentSecondary;
  static const Color errorColor = AppColors.error;
  static const Color successColor = AppColors.success;

  static const Color darkBackgroundStart = Color(0xFF040404);
  static const Color darkBackgroundEnd = Color(0xFF101114);

  static const Color lightBackgroundStart = Color(0xFFF5F6FA);
  static const Color lightBackgroundEnd = Color(0xFFE8EAF6);

  static const Color glassTintDark = AppColors.glassTint;
  static const Color glassTintLight = Color(0x99FFFFFF);
  static const Color glassBorderDark = AppColors.glassBorder;
  static const Color glassBorderLight = Color(0x4DFFFFFF);

  static const double cardBorderRadius = 24.0;
  static const double smallBorderRadius = 12.0;
  static const double glassBlurSigma = 15.0;

  static const double blurLight = 8.0;
  static const double blurMedium = 15.0;
  static const double blurStrong = 24.0;

  static const double radiusSmall = smallBorderRadius;
  static const double radiusMedium = 16.0;
  static const double radiusLarge = cardBorderRadius;

  static const double spacingXS = 4.0;
  static const double spacingS = 8.0;
  static const double spacingM = 16.0;
  static const double spacingL = 24.0;
  static const double spacingXL = 32.0;
  static const double spacingXXL = 48.0;

  static const String fontFamily = 'SF Pro Display';

  static TextTheme _buildTextTheme(Color baseColor) {
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 32,
        fontWeight: FontWeight.w700,
        color: baseColor,
        letterSpacing: -0.5,
      ),
      headlineMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: baseColor,
      ),
      bodyLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: baseColor,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: baseColor.withValues(alpha: 0.7),
      ),
    );
  }

  static ThemeData get darkTheme {
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radiusMedium),
      borderSide: const BorderSide(color: AppColors.glassBorder),
    );

    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      primaryColor: primaryColor,
      colorScheme: const ColorScheme.dark(
        primary: primaryColor,
        secondary: secondaryColor,
        error: errorColor,
        surface: AppColors.surface,
      ),
      textTheme: _buildTextTheme(Colors.white),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.glassTint,
        hintStyle: const TextStyle(color: AppColors.textTertiary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: spacingM,
          vertical: spacingM,
        ),
        border: outline,
        enabledBorder: outline,
        focusedBorder: outline.copyWith(
          borderSide: const BorderSide(
            color: AppColors.glassBorderFocus,
            width: 1.2,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceElevated,
        behavior: SnackBarBehavior.floating,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          side: const BorderSide(color: AppColors.glassBorder),
        ),
      ),
      splashFactory: NoSplash.splashFactory,
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: lightBackgroundStart,
      primaryColor: primaryColor,
      colorScheme: const ColorScheme.light(
        primary: primaryColor,
        secondary: secondaryColor,
        error: errorColor,
        surface: lightBackgroundEnd,
      ),
      textTheme: _buildTextTheme(const Color(0xFF1A1A2E)),
      splashFactory: NoSplash.splashFactory,
    );
  }

  static LinearGradient get darkBackgroundGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [darkBackgroundStart, darkBackgroundEnd],
  );

  static LinearGradient get lightBackgroundGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [lightBackgroundStart, lightBackgroundEnd],
  );
}
