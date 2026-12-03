import 'package:flutter/material.dart';

/// Centralized spacing tokens for Mustard Seed's calm botanical layout.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;

  static const EdgeInsets screenPadding = EdgeInsets.fromLTRB(20, 8, 20, 32);
  static const EdgeInsets cardPadding = EdgeInsets.all(20);
  static const EdgeInsets compactCardPadding = EdgeInsets.all(16);
}

/// Centralized corner radius tokens (18–24px cards, pill badges, soft controls).
abstract final class AppRadii {
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double pill = 999;

  static final BorderRadius card = BorderRadius.circular(lg);
  static final BorderRadius heroCard = BorderRadius.circular(xl);
  static final BorderRadius control = BorderRadius.circular(md);
  static final BorderRadius chip = BorderRadius.circular(sm);
  static final BorderRadius fullPill = BorderRadius.circular(pill);
}

/// Restrained botanical motion durations.
abstract final class AppDurations {
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration normal = Duration(milliseconds: 280);
  static const Duration slow = Duration(milliseconds: 450);
  static const Duration botanical = Duration(milliseconds: 650);
}

/// Subtle elevation shadows tailored for warm ivory light mode.
abstract final class AppShadows {
  static List<BoxShadow> card(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const [];
    }
    return [
      BoxShadow(
        color: const Color(0xFF252820).withValues(alpha: 0.045),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
      BoxShadow(
        color: const Color(0xFF526B45).withValues(alpha: 0.03),
        blurRadius: 6,
        offset: const Offset(0, 2),
      ),
    ];
  }

  static List<BoxShadow> subtle(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const [];
    }
    return [
      BoxShadow(
        color: const Color(0xFF252820).withValues(alpha: 0.035),
        blurRadius: 10,
        offset: const Offset(0, 3),
      ),
    ];
  }
}

/// Harmonious editorial serif + modern sans-serif typography helpers.
///
/// Uses platform-native serif (`Georgia` with `serif` fallback) and clean
/// sans-serif without requiring external paid font services.
abstract final class AppTypography {
  static const String editorialSerifFamily = 'Georgia';
  static const List<String> editorialSerifFallback = <String>[
    'Times New Roman',
    'serif',
  ];

  static TextStyle editorialHeading(
    BuildContext context, {
    double fontSize = 24,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    double height = 1.24,
  }) {
    final theme = Theme.of(context);
    return TextStyle(
      fontFamily: editorialSerifFamily,
      fontFamilyFallback: editorialSerifFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: -0.2,
      color: color ?? theme.colorScheme.onSurface,
    );
  }

  static TextStyle scriptureText(
    BuildContext context, {
    double fontSize = 18,
    FontWeight fontWeight = FontWeight.w400,
    FontStyle fontStyle = FontStyle.normal,
    Color? color,
    double height = 1.62,
  }) {
    final theme = Theme.of(context);
    return TextStyle(
      fontFamily: editorialSerifFamily,
      fontFamilyFallback: editorialSerifFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontStyle: fontStyle,
      height: height,
      color: color ?? theme.colorScheme.onSurface,
    );
  }

  static TextStyle sectionOverline(BuildContext context, {Color? color}) {
    final theme = Theme.of(context);
    return TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.2,
      color: color ?? theme.colorScheme.onSurfaceVariant,
    );
  }
}
