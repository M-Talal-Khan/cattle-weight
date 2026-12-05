import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Apple Human Interface Guidelines (HIG) color tokens and ThemeData builders.
/// Intentionally avoids green accents in favor of Apple System Blue, Indigo, and Warm Amber.
class HigColors {
  const HigColors({
    required this.isDark,
    required this.canvas,
    required this.card,
    required this.tertiaryFill,
    required this.separator,
    required this.accent,
    required this.indigo,
    required this.amber,
    required this.red,
    required this.label,
    required this.secondaryLabel,
    required this.tertiaryLabel,
  });

  final bool isDark;
  final Color canvas;
  final Color card;
  final Color tertiaryFill;
  final Color separator;
  final Color accent;
  final Color indigo;
  final Color amber;
  final Color red;
  final Color label;
  final Color secondaryLabel;
  final Color tertiaryLabel;

  static const light = HigColors(
    isDark: false,
    canvas: Color(0xFFF2F2F7),
    card: Color(0xFFFFFFFF),
    tertiaryFill: Color(0xFFEFEFF4),
    separator: Color(0xFFE5E5EA),
    accent: Color(0xFF007AFF),
    indigo: Color(0xFF5856D6),
    amber: Color(0xFFFF9500),
    red: Color(0xFFFF3B30),
    label: Color(0xFF1C1C1E),
    secondaryLabel: Color(0xFF6E6E73),
    tertiaryLabel: Color(0xFF8E8E93),
  );

  static const dark = HigColors(
    isDark: true,
    canvas: Color(0xFF000000),
    card: Color(0xFF1C1C1E),
    tertiaryFill: Color(0xFF2C2C2E),
    separator: Color(0xFF38383A),
    accent: Color(0xFF0A84FF),
    indigo: Color(0xFF5E5CE6),
    amber: Color(0xFFFF9F0A),
    red: Color(0xFFFF453A),
    label: Color(0xFFFFFFFF),
    secondaryLabel: Color(0xFF98989D),
    tertiaryLabel: Color(0xFF636366),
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
      error: c.red,
      onError: Colors.white,
      surface: c.card,
      onSurface: c.label,
    );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: c.canvas,
      dividerColor: c.separator,
      splashFactory: NoSplash.splashFactory,
      highlightColor: c.accent.withValues(alpha: 0.08),
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: c.isDark ? Brightness.dark : Brightness.light,
        primaryColor: c.accent,
        scaffoldBackgroundColor: c.canvas,
        barBackgroundColor: c.card,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.canvas,
        foregroundColor: c.label,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: c.label,
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: c.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: c.separator, width: 0.8),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.tertiaryFill,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        hintStyle: TextStyle(color: c.tertiaryLabel, fontSize: 15),
        labelStyle: TextStyle(color: c.secondaryLabel, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: c.separator, width: 0.6),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: c.accent, width: 1.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
