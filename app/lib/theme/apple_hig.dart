import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Restrained Hardware-Flagship Monochrome & Smoked-Glass Design System
/// Inspired by Google Antigravity, Samsung, and OPPO web aesthetics:
/// Deep matte obsidian, clean architectural whitespace, subtle frosted glass,
/// crisp high-contrast actions, and zero cluttered rainbow gradients or green.
class HigColors {
  const HigColors({
    required this.isDark,
    required this.canvas,
    required this.card,
    required this.cardSolid,
    required this.tertiaryFill,
    required this.separator,
    required this.accent,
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
  final Color card;
  final Color cardSolid;
  final Color tertiaryFill;
  final Color separator;
  final Color accent;
  final Color indigo;
  final Color cyan;
  final Color amber;
  final Color red;
  final Color label;
  final Color secondaryLabel;
  final Color tertiaryLabel;

  LinearGradient get primaryGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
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
    canvas: Color(0xFF090A0F),
    card: Color(0x0FFFFFFF),
    cardSolid: Color(0xFF12141C),
    tertiaryFill: Color(0x12FFFFFF),
    separator: Color(0x1FFFFFFF),
    accent: Color(0xFF3B82F6),
    indigo: Color(0xFF64748B),
    cyan: Color(0xFF60A5FA),
    amber: Color(0xFFF59E0B),
    red: Color(0xFFEF4444),
    label: Color(0xFFF8FAFC),
    secondaryLabel: Color(0xFF94A3B8),
    tertiaryLabel: Color(0xFF64748B),
  );

  static const light = HigColors(
    isDark: false,
    canvas: Color(0xFFF7F8FA),
    card: Color(0xD9FFFFFF),
    cardSolid: Color(0xFFFFFFFF),
    tertiaryFill: Color(0xFFEEF1F6),
    separator: Color(0xFFE2E6EE),
    accent: Color(0xFF2563EB),
    indigo: Color(0xFF475569),
    cyan: Color(0xFF2563EB),
    amber: Color(0xFFD97706),
    red: Color(0xFFDC2626),
    label: Color(0xFF0B0F19),
    secondaryLabel: Color(0xFF525E71),
    tertiaryLabel: Color(0xFF94A3B8),
  );

  static HigColors of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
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
      onPrimary: Colors.white,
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
      highlightColor: c.label.withValues(alpha: 0.05),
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
          letterSpacing: -0.3,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.isDark
            ? const Color(0x0DFFFFFF)
            : const Color(0xCCF1F4F9),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
        hintStyle: GoogleFonts.inter(color: c.tertiaryLabel, fontSize: 14),
        labelStyle: GoogleFonts.inter(
          color: c.secondaryLabel,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        prefixIconColor: c.secondaryLabel,
        suffixIconColor: c.secondaryLabel,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.separator, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.separator, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: c.isDark ? Colors.white54 : c.label,
            width: 1.4,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.cardSolid,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: c.separator),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.cardSolid,
        contentTextStyle: GoogleFonts.inter(color: c.label, fontSize: 13.5),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: c.separator),
        ),
      ),
    );
  }
}
