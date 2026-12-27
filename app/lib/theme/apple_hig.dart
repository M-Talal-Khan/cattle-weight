import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Shared motion tokens following crisp exponential ease-out curves
/// (never ease-in for UI controls; keep routine transitions under 250ms).
class HigMotion {
  static const Curve easeOut = Cubic(0.23, 1, 0.32, 1);
  static const Curve easeInOut = Cubic(0.77, 0, 0.175, 1);
  static const Duration press = Duration(milliseconds: 100);
  static const Duration quick = Duration(milliseconds: 150);
  static const Duration panel = Duration(milliseconds: 200);
}

/// KiloMoo Clean Editorial Light & Warm-Charcoal Dark Design System.
/// Uses pure tonal surface elevation and soft natural shadows instead of
/// boxy wireframe borders or glowing AI-dashboard gradients.
class HigColors {
  const HigColors({
    required this.isDark,
    required this.canvas,
    required this.surfaceWell,
    required this.card,
    required this.cardSolid,
    required this.cardElevated,
    required this.tertiaryFill,
    required this.separator,
    required this.borderHover,
    required this.accent,
    required this.accentSubtle,
    required this.indigo,
    required this.cyan,
    required this.amber,
    required this.red,
    required this.label,
    required this.secondaryLabel,
    required this.tertiaryLabel,
  });

  final bool isDark;
  final Color canvas;
  final Color surfaceWell;
  final Color card;
  final Color cardSolid;
  final Color cardElevated;
  final Color tertiaryFill;
  final Color separator;
  final Color borderHover;
  final Color accent;
  final Color accentSubtle;
  final Color indigo;
  final Color cyan;
  final Color amber;
  final Color red;
  final Color label;
  final Color secondaryLabel;
  final Color tertiaryLabel;

  List<BoxShadow> get cardShadow => isDark
      ? const [
          BoxShadow(
            color: Color(0x36000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x0B0F172A),
            blurRadius: 28,
            offset: Offset(0, 8),
          ),
          BoxShadow(
            color: Color(0x050F172A),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ];

  LinearGradient get primaryGradient => LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [accent, cyan],
  );

  LinearGradient get buttonGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [accent, accent],
  );

  /// Warm Apple-Carbon / Studio Charcoal Dark Mode (zero cold navy, zero neon cyan).
  static const dark = HigColors(
    isDark: true,
    canvas: Color(0xFF141518),
    surfaceWell: Color(0xFF191B1F),
    card: Color(0xFF1F2228),
    cardSolid: Color(0xFF1F2228),
    cardElevated: Color(0xFF282C34),
    tertiaryFill: Color(0xFF252830),
    separator: Color(0xFF2C3039),
    borderHover: Color(0xFF3E4451),
    accent: Color(0xFF4F8EF7),
    accentSubtle: Color(0x224F8EF7),
    indigo: Color(0xFF8B93A4),
    cyan: Color(0xFF60A5FA),
    amber: Color(0xFFF59E0B),
    red: Color(0xFFEF4444),
    label: Color(0xFFF3F4F6),
    secondaryLabel: Color(0xFFB3B9C5),
    tertiaryLabel: Color(0xFF949CAD),
  );

  /// Crisp Alabaster & Pure White Light Mode (Default).
  static const light = HigColors(
    isDark: false,
    canvas: Color(0xFFF4F6FA),
    surfaceWell: Color(0xFFEEF2F7),
    card: Color(0xFFFFFFFF),
    cardSolid: Color(0xFFFFFFFF),
    cardElevated: Color(0xFFF8FAFC),
    tertiaryFill: Color(0xFFEEF2F7),
    separator: Color(0xFFE5E9F2),
    borderHover: Color(0xFFCBD5E1),
    accent: Color(0xFF2563EB),
    accentSubtle: Color(0x142563EB),
    indigo: Color(0xFF475569),
    cyan: Color(0xFF2563EB),
    amber: Color(0xFFD97706),
    red: Color(0xFFDC2626),
    label: Color(0xFF0F172A),
    secondaryLabel: Color(0xFF475569),
    tertiaryLabel: Color(0xFF526074),
  );

  static HigColors of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

class HigTypography {
  static const String fontFamily = 'Inter';

  static TextStyle mono({
    required Color color,
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.w600,
    double letterSpacing = 0.2,
    double? height,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: const ['monospace'],
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle display({
    required Color color,
    double fontSize = 52,
    FontWeight fontWeight = FontWeight.w800,
    double letterSpacing = -1.8,
    double height = 1.08,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static TextStyle heading({
    required Color color,
    double fontSize = 26,
    FontWeight fontWeight = FontWeight.w700,
    double letterSpacing = -0.7,
    double height = 1.2,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
    );
  }
}

class AppleHigTheme {
  static ThemeData light() => _build(HigColors.light);
  static ThemeData dark() => _build(HigColors.dark);

  static ThemeData _build(HigColors c) {
    final base = c.isDark
        ? ThemeData(
            brightness: Brightness.dark,
            fontFamily: HigTypography.fontFamily,
          )
        : ThemeData(
            brightness: Brightness.light,
            fontFamily: HigTypography.fontFamily,
          );
    final scheme = ColorScheme(
      brightness: c.isDark ? Brightness.dark : Brightness.light,
      primary: c.accent,
      onPrimary: Colors.white,
      secondary: c.indigo,
      onSecondary: Colors.white,
      tertiary: c.cyan,
      error: c.red,
      onError: Colors.white,
      surface: c.cardSolid,
      onSurface: c.label,
    );

    final interTheme = base.textTheme.apply(
      fontFamily: HigTypography.fontFamily,
      bodyColor: c.label,
      displayColor: c.label,
    );

    return base.copyWith(
      colorScheme: scheme,
      textTheme: interTheme,
      scaffoldBackgroundColor: c.canvas,
      dividerColor: c.separator,
      splashFactory: NoSplash.splashFactory,
      highlightColor: c.label.withValues(alpha: 0.04),
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: c.isDark ? Brightness.dark : Brightness.light,
        primaryColor: c.accent,
        scaffoldBackgroundColor: c.canvas,
        barBackgroundColor: c.cardSolid,
        textTheme: CupertinoTextThemeData(
          primaryColor: c.accent,
          textStyle: TextStyle(
            fontFamily: HigTypography.fontFamily,
            color: c.label,
            fontSize: 15,
          ),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: c.label,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: HigTypography.fontFamily,
          color: c.label,
          fontSize: 17.5,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.35,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceWell,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        hintStyle: TextStyle(
          fontFamily: HigTypography.fontFamily,
          color: c.tertiaryLabel,
          fontSize: 14.5,
        ),
        labelStyle: TextStyle(
          fontFamily: HigTypography.fontFamily,
          color: c.secondaryLabel,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        prefixIconColor: c.secondaryLabel,
        suffixIconColor: c.secondaryLabel,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: c.accent, width: 1.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.cardSolid,
        elevation: 12,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.cardElevated,
        contentTextStyle: TextStyle(
          fontFamily: HigTypography.fontFamily,
          color: c.label,
          fontSize: 14,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
        ),
      ),
    );
  }
}
