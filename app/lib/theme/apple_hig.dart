import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Graphite Optical Instrument & Editorial Slate Design System.
/// Engineered for scientific computer-vision & livestock biometry software:
/// - Calibrated obsidian-graphite dark surfaces with distinct elevation tiers
/// - Machined 1px hairlines and recessed telemetry wells
/// - Restrained optical sky-cyan precision accent + ochre calibration marker tint
/// - Zero green accents and zero generic AI-dashboard neon/purple gradients.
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

  LinearGradient get primaryGradient => LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [accent, cyan],
  );

  LinearGradient get buttonGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: isDark
        ? [const Color(0xFFF8FAFC), const Color(0xFFE2E8F0)]
        : [const Color(0xFF0F172A), const Color(0xFF1E293B)],
  );

  static const dark = HigColors(
    isDark: true,
    canvas: Color(0xFF0A0D12),
    surfaceWell: Color(0xFF0E1219),
    card: Color(0xDD121721),
    cardSolid: Color(0xFF131822),
    cardElevated: Color(0xFF1A212E),
    tertiaryFill: Color(0xFF171E2A),
    separator: Color(0xFF232C3D),
    borderHover: Color(0xFF394863),
    accent: Color(0xFF38BDF8),
    accentSubtle: Color(0x1C38BDF8),
    indigo: Color(0xFF64748B),
    cyan: Color(0xFF7DD3FC),
    amber: Color(0xFFF59E0B),
    red: Color(0xFFEF4444),
    label: Color(0xFFF1F5F9),
    secondaryLabel: Color(0xFF94A3B8),
    tertiaryLabel: Color(0xFF64748B),
  );

  static const light = HigColors(
    isDark: false,
    canvas: Color(0xFFF7F9FC),
    surfaceWell: Color(0xFFF1F5F9),
    card: Color(0xF7FFFFFF),
    cardSolid: Color(0xFFFFFFFF),
    cardElevated: Color(0xFFF8FAFC),
    tertiaryFill: Color(0xFFEEF2F8),
    separator: Color(0xFFE2E8F0),
    borderHover: Color(0xFF94A3B8),
    accent: Color(0xFF2563EB),
    accentSubtle: Color(0x142563EB),
    indigo: Color(0xFF475569),
    cyan: Color(0xFF0284C7),
    amber: Color(0xFFD97706),
    red: Color(0xFFDC2626),
    label: Color(0xFF0F172A),
    secondaryLabel: Color(0xFF475569),
    tertiaryLabel: Color(0xFF64748B),
  );

  static HigColors of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

/// Editorial + Technical Monospace Typography Helpers (`Inter` + `JetBrains Mono`).
class HigTypography {
  static TextStyle mono({
    required Color color,
    double fontSize = 11.5,
    FontWeight fontWeight = FontWeight.w600,
    double letterSpacing = 0.4,
    double? height,
  }) {
    return GoogleFonts.jetBrainsMono(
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
    double fontSize = 48,
    FontWeight fontWeight = FontWeight.w700,
    double letterSpacing = -1.8,
    double height = 1.08,
  }) {
    return GoogleFonts.inter(
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  static TextStyle heading({
    required Color color,
    double fontSize = 24,
    FontWeight fontWeight = FontWeight.w700,
    double letterSpacing = -0.7,
    double height = 1.2,
  }) {
    return GoogleFonts.inter(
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
    final base = c.isDark ? ThemeData.dark() : ThemeData.light();
    final scheme = ColorScheme(
      brightness: c.isDark ? Brightness.dark : Brightness.light,
      primary: c.accent,
      onPrimary: c.isDark ? const Color(0xFF08111B) : Colors.white,
      secondary: c.indigo,
      onSecondary: Colors.white,
      tertiary: c.cyan,
      error: c.red,
      onError: Colors.white,
      surface: c.cardSolid,
      onSurface: c.label,
    );

    final interTheme = GoogleFonts.interTextTheme(base.textTheme).apply(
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
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: c.label,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.inter(
          color: c.label,
          fontSize: 16.5,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.35,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceWell,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 14,
        ),
        hintStyle: GoogleFonts.inter(color: c.tertiaryLabel, fontSize: 14),
        labelStyle: GoogleFonts.inter(
          color: c.secondaryLabel,
          fontSize: 13.2,
          fontWeight: FontWeight.w500,
        ),
        prefixIconColor: c.secondaryLabel,
        suffixIconColor: c.secondaryLabel,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: c.separator, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: c.separator, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: c.accent, width: 1.4),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.cardSolid,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: c.separator),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.cardElevated,
        contentTextStyle: GoogleFonts.inter(color: c.label, fontSize: 13.5),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
          side: BorderSide(color: c.separator),
        ),
      ),
    );
  }
}
