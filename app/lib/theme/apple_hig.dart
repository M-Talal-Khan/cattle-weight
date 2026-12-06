import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Luxury Aurora Glassmorphism palette & Inter typography system.
/// Strictly zero green: uses Royal Indigo, Electric Violet, Sky Sapphire, Solar Gold, and Coral Rose.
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
    colors: [accent, indigo, cyan],
  );

  LinearGradient get buttonGradient => LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [accent, indigo],
  );

  LinearGradient get warmGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [amber, const Color(0xFFEC4899)],
  );

  static const dark = HigColors(
    isDark: true,
    canvas: Color(0xFF070B14),
    card: Color(0x14FFFFFF),
    cardSolid: Color(0xFF0F172A),
    tertiaryFill: Color(0x12FFFFFF),
    separator: Color(0x26FFFFFF),
    accent: Color(0xFF6366F1),
    indigo: Color(0xFF8B5CF6),
    cyan: Color(0xFF38BDF8),
    amber: Color(0xFFF59E0B),
    red: Color(0xFFF43F5E),
    label: Color(0xFFF8FAFC),
    secondaryLabel: Color(0xFF94A3B8),
    tertiaryLabel: Color(0xFF64748B),
  );

  static const light = HigColors(
    isDark: false,
    canvas: Color(0xFFF1F5FC),
    card: Color(0xCCFFFFFF),
    cardSolid: Color(0xFFFFFFFF),
    tertiaryFill: Color(0xFFE8EEF8),
    separator: Color(0xFFD6E0F0),
    accent: Color(0xFF4F46E5),
    indigo: Color(0xFF7C3AED),
    cyan: Color(0xFF0284C7),
    amber: Color(0xFFD97706),
    red: Color(0xFFE11D48),
    label: Color(0xFF0F172A),
    secondaryLabel: Color(0xFF475569),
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
      splashFactory: InkSparkle.splashFactory,
      highlightColor: c.accent.withValues(alpha: 0.08),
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
          fontSize: 17,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.isDark
            ? const Color(0x14FFFFFF)
            : const Color(0xB8EEF2FA),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
        hintStyle: GoogleFonts.inter(color: c.tertiaryLabel, fontSize: 14.5),
        labelStyle: GoogleFonts.inter(
          color: c.secondaryLabel,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        prefixIconColor: c.secondaryLabel,
        suffixIconColor: c.secondaryLabel,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: c.separator, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: c.separator, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: c.accent, width: 1.7),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.cardSolid,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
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
