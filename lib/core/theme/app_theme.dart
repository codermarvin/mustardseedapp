import 'package:flutter/material.dart';

/// Calm botanical color palette and design tokens for Mustard Seed.
abstract final class AppColors {
  // Botanical greens
  static const Color forestGreen = Color(0xFF2D5A3D);
  static const Color sageGreen = Color(0xFF5B8A68);
  static const Color softSage = Color(0xFFEAF1E7);

  // Mustard & earth accents
  static const Color mustardGold = Color(0xFFD4A017);
  static const Color warmMustardSoft = Color(0xFFF9F1D8);
  static const Color earthBrown = Color(0xFF6D4C3D);
  static const Color soilDark = Color(0xFF4A3328);

  // Warm cream & neutral surfaces
  static const Color warmCream = Color(0xFFFAF7F0);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color inkDark = Color(0xFF1F2B23);
  static const Color mutedText = Color(0xFF5A685E);

  // Dark mode botanical surfaces
  static const Color darkBg = Color(0xFF131B16);
  static const Color darkSurface = Color(0xFF1C2720);
  static const Color darkCard = Color(0xFF233128);
  static const Color darkInk = Color(0xFFF2F5F0);
  static const Color darkMuted = Color(0xFFA7B8AC);

  // Special SBR_E.pdf markers
  static const Color historicalRedDiamond = Color(0xFFC0392B);
  static const Color chronologicalBlueDot = Color(0xFF2980B9);
}

abstract final class AppTheme {
  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.forestGreen,
      brightness: Brightness.light,
      primary: AppColors.forestGreen,
      onPrimary: Colors.white,
      secondary: AppColors.mustardGold,
      onSecondary: AppColors.inkDark,
      tertiary: AppColors.earthBrown,
      surface: AppColors.warmCream,
      onSurface: AppColors.inkDark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.warmCream,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.warmCream,
        foregroundColor: AppColors.inkDark,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppColors.forestGreen.withValues(alpha: 0.08)),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.forestGreen,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.forestGreen,
          side: const BorderSide(color: AppColors.forestGreen, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.cardLight,
        indicatorColor: AppColors.softSage,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.forestGreen : AppColors.mutedText,
          );
        }),
      ),
    );
  }

  static ThemeData dark() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.sageGreen,
      brightness: Brightness.dark,
      primary: const Color(0xFF7BB88D),
      onPrimary: AppColors.darkBg,
      secondary: AppColors.mustardGold,
      onSecondary: AppColors.darkBg,
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkInk,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.darkBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkBg,
        foregroundColor: AppColors.darkInk,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF7BB88D),
          foregroundColor: AppColors.darkBg,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.darkSurface,
        indicatorColor: AppColors.forestGreen.withValues(alpha: 0.5),
      ),
    );
  }

  static ThemeMode parseThemeMode(String mode) {
    switch (mode) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }
}
