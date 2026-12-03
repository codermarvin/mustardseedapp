import 'package:flutter/material.dart';

import 'design_tokens.dart';

/// Refined botanical color palette and design tokens for Mustard Seed.
abstract final class AppColors {
  // Primary botanical palette
  static const Color deepOlive = Color(0xFF526B45);
  static const Color warmIvory = Color(0xFFF7F4EA);
  static const Color mustardGold = Color(0xFFD9A441);
  static const Color softSage = Color(0xFFDCE6D5);
  static const Color charcoal = Color(0xFF252820);
  static const Color mutedText = Color(0xFF77796F);

  // Supporting accessible & earth accents
  static const Color sageGreen = Color(0xFF6E8B5E);
  static const Color warmMustardSoft = Color(0xFFF6EBD2);
  static const Color earthBrown = Color(0xFF6E513F);
  static const Color soilDark = Color(0xFF4B372B);
  static const Color mutedTextAccessible = Color(0xFF5C5F55);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color cardIvory = Color(0xFFFDFBF6);
  static const Color hairlineLight = Color(0xFFE7E2D4);

  // Backward-compatible semantic aliases
  static const Color forestGreen = deepOlive;
  static const Color warmCream = warmIvory;
  static const Color inkDark = charcoal;

  // Dark mode botanical surfaces
  static const Color darkBg = Color(0xFF151914);
  static const Color darkSurface = Color(0xFF1D221B);
  static const Color darkCard = Color(0xFF252C22);
  static const Color darkOliveAccent = Color(0xFF93B381);
  static const Color darkGold = Color(0xFFE5B85C);
  static const Color darkInk = Color(0xFFF2F0E8);
  static const Color darkMuted = Color(0xFFA9B1A3);
  static const Color hairlineDark = Color(0xFF31392E);

  // Special SBR_E.pdf markers
  static const Color historicalRedDiamond = Color(0xFFC0392B);
  static const Color chronologicalBlueDot = Color(0xFF2980B9);
}

abstract final class AppTheme {
  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.deepOlive,
      brightness: Brightness.light,
      primary: AppColors.deepOlive,
      onPrimary: Colors.white,
      primaryContainer: AppColors.softSage,
      onPrimaryContainer: AppColors.charcoal,
      secondary: AppColors.mustardGold,
      onSecondary: AppColors.charcoal,
      secondaryContainer: AppColors.warmMustardSoft,
      onSecondaryContainer: AppColors.charcoal,
      tertiary: AppColors.earthBrown,
      onTertiary: Colors.white,
      surface: AppColors.warmIvory,
      onSurface: AppColors.charcoal,
      onSurfaceVariant: AppColors.mutedTextAccessible,
      surfaceContainerLowest: AppColors.cardLight,
      surfaceContainerLow: AppColors.cardIvory,
      surfaceContainer: const Color(0xFFF1EDE0),
      surfaceContainerHighest: const Color(0xFFEAE5D6),
      outline: AppColors.hairlineLight,
      outlineVariant: const Color(0xFFE6E1D3),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.warmIvory,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.warmIvory,
        foregroundColor: AppColors.charcoal,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.card,
          side: BorderSide(
            color: AppColors.deepOlive.withValues(alpha: 0.10),
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.deepOlive,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: AppRadii.control),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.deepOlive,
          minimumSize: const Size(48, 50),
          side: BorderSide(
            color: AppColors.deepOlive.withValues(alpha: 0.45),
            width: 1.2,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: AppRadii.control),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.deepOlive,
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(borderRadius: AppRadii.control),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.cardLight,
        selectedColor: AppColors.softSage,
        side: BorderSide(
          color: AppColors.deepOlive.withValues(alpha: 0.14),
        ),
        shape: RoundedRectangleBorder(borderRadius: AppRadii.chip),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.charcoal,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.warmIvory.withValues(alpha: 0.65),
        border: OutlineInputBorder(
          borderRadius: AppRadii.control,
          borderSide: BorderSide(
            color: AppColors.deepOlive.withValues(alpha: 0.18),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadii.control,
          borderSide: BorderSide(
            color: AppColors.deepOlive.withValues(alpha: 0.18),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadii.control,
          borderSide: const BorderSide(
            color: AppColors.deepOlive,
            width: 1.5,
          ),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.deepOlive,
        inactiveTrackColor: AppColors.softSage,
        thumbColor: AppColors.deepOlive,
        overlayColor: AppColors.deepOlive.withValues(alpha: 0.14),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.mutedText.withValues(alpha: 0.45);
          }
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return AppColors.mutedTextAccessible;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.hairlineLight.withValues(alpha: 0.55);
          }
          if (states.contains(WidgetState.selected)) {
            return AppColors.deepOlive;
          }
          return const Color(0xFFEAE5D6);
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.hairlineLight;
          }
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return const Color(0xFFC5BEB0);
        }),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.hairlineLight,
        thickness: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.cardLight,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.softSage,
        elevation: 0,
        height: 70,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? AppColors.deepOlive
                : AppColors.mutedTextAccessible,
            size: 23,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? AppColors.deepOlive
                : AppColors.mutedTextAccessible,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.charcoal,
        contentTextStyle: const TextStyle(color: AppColors.warmIvory),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: AppRadii.control),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.cardLight,
        shape: RoundedRectangleBorder(borderRadius: AppRadii.heroCard),
      ),
    );
  }

  static ThemeData dark() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.darkOliveAccent,
      brightness: Brightness.dark,
      primary: AppColors.darkOliveAccent,
      onPrimary: AppColors.darkBg,
      primaryContainer: const Color(0xFF2E3C29),
      onPrimaryContainer: AppColors.darkInk,
      secondary: AppColors.darkGold,
      onSecondary: AppColors.darkBg,
      secondaryContainer: const Color(0xFF3A311D),
      onSecondaryContainer: AppColors.darkInk,
      tertiary: const Color(0xFFC49E87),
      onTertiary: AppColors.darkBg,
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkInk,
      onSurfaceVariant: AppColors.darkMuted,
      surfaceContainerLowest: AppColors.darkBg,
      surfaceContainerLow: AppColors.darkSurface,
      surfaceContainer: AppColors.darkCard,
      surfaceContainerHighest: const Color(0xFF30382C),
      outline: AppColors.hairlineDark,
      outlineVariant: const Color(0xFF2B3328),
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
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.card,
          side: BorderSide(color: Colors.white.withValues(alpha: 0.07)),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.darkOliveAccent,
          foregroundColor: AppColors.darkBg,
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: AppRadii.control),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkOliveAccent,
          minimumSize: const Size(48, 50),
          side: BorderSide(
            color: AppColors.darkOliveAccent.withValues(alpha: 0.5),
            width: 1.2,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: AppRadii.control),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.darkOliveAccent,
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(borderRadius: AppRadii.control),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.darkSurface,
        selectedColor: const Color(0xFF2F402A),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.09)),
        shape: RoundedRectangleBorder(borderRadius: AppRadii.chip),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.darkInk,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurface,
        border: OutlineInputBorder(
          borderRadius: AppRadii.control,
          borderSide: const BorderSide(color: AppColors.hairlineDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadii.control,
          borderSide: const BorderSide(color: AppColors.hairlineDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadii.control,
          borderSide: const BorderSide(
            color: AppColors.darkOliveAccent,
            width: 1.5,
          ),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.darkOliveAccent,
        inactiveTrackColor: AppColors.hairlineDark,
        thumbColor: AppColors.darkOliveAccent,
        overlayColor: AppColors.darkOliveAccent.withValues(alpha: 0.16),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.darkMuted.withValues(alpha: 0.35);
          }
          if (states.contains(WidgetState.selected)) {
            return AppColors.darkBg;
          }
          return AppColors.darkMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.hairlineDark.withValues(alpha: 0.5);
          }
          if (states.contains(WidgetState.selected)) {
            return AppColors.darkOliveAccent;
          }
          return const Color(0xFF2B3328);
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.hairlineDark;
          }
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return const Color(0xFF5A6555);
        }),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.hairlineDark,
        thickness: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.deepOlive.withValues(alpha: 0.55),
        elevation: 0,
        height: 70,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? AppColors.darkInk : AppColors.darkMuted,
            size: 23,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.darkInk : AppColors.darkMuted,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF2D362A),
        contentTextStyle: const TextStyle(color: AppColors.darkInk),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: AppRadii.control),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.darkCard,
        shape: RoundedRectangleBorder(borderRadius: AppRadii.heroCard),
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
