import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Shared motion tokens: crisp exponential ease-out curves
/// (never ease-in for UI controls; routine transitions under 200ms).
class HigMotion {
  static const Curve easeOut = Cubic(0.23, 1, 0.32, 1);
  static const Curve easeInOut = Cubic(0.77, 0, 0.175, 1);
  static const Duration press = Duration(milliseconds: 95);
  static const Duration quick = Duration(milliseconds: 150);
  static const Duration panel = Duration(milliseconds: 200);
}

/// KiloMoo "Field Ledger & Optical Cobalt" Design System.
/// Grounded in daylight-first agricultural software (limestone paper & crisp
/// architectural hairlines) anchored directly to the KiloMoo logo pigments:
/// - Logo Cobalt:     #2B56C6 (sampled from #3058C8)
/// - Logo Midnight:   #0A1633 (sampled from #081838)
/// - Logo Crosshair:  #1E8E4E / #38C870 (sampled from #38C870)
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
    required this.brandInk,
    required this.emerald,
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
  final Color brandInk;
  final Color emerald;
  final Color indigo;
  final Color cyan;
  final Color amber;
  final Color red;
  final Color label;
  final Color secondaryLabel;
  final Color tertiaryLabel;

  /// Elevation declared once via crisp 1px hairline borders — zero shadow soup.
  List<BoxShadow> get cardShadow => const [];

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

  /// Night Barn Dark Mode — directly derived from logo midnight (#081838).
  static const dark = HigColors(
    isDark: true,
    canvas: Color(0xFF0B1220),
    surfaceWell: Color(0xFF111A2C),
    card: Color(0xFF152036),
    cardSolid: Color(0xFF152036),
    cardElevated: Color(0xFF1C2B47),
    tertiaryFill: Color(0xFF1B2842),
    separator: Color(0xFF24324D),
    borderHover: Color(0xFF3E537A),
    accent: Color(0xFF5B96F7),
    accentSubtle: Color(0x225B96F7),
    brandInk: Color(0xFF060B15),
    emerald: Color(0xFF38C870),
    indigo: Color(0xFF8CA0C2),
    cyan: Color(0xFF60A8F8),
    amber: Color(0xFFF59E0B),
    red: Color(0xFFEF4444),
    label: Color(0xFFF4F6FA),
    secondaryLabel: Color(0xFFB6C2D6),
    tertiaryLabel: Color(0xFF8D9CB5),
  );

  /// Limestone Field Light Mode (Default) — cuts outdoor glare with logo blue & ink.
  static const light = HigColors(
    isDark: false,
    canvas: Color(0xFFF6F5F1),
    surfaceWell: Color(0xFFECEAE3),
    card: Color(0xFFFFFFFF),
    cardSolid: Color(0xFFFFFFFF),
    cardElevated: Color(0xFFFAF9F6),
    tertiaryFill: Color(0xFFEAE7DF),
    separator: Color(0xFFDDDAD0),
    borderHover: Color(0xFFB5B0A3),
    accent: Color(0xFF2B56C6),
    accentSubtle: Color(0x142B56C6),
    brandInk: Color(0xFF0A1633),
    emerald: Color(0xFF1E8E4E),
    indigo: Color(0xFF3F4E66),
    cyan: Color(0xFF1E8E4E),
    amber: Color(0xFFB45309),
    red: Color(0xFFC53030),
    label: Color(0xFF0A1633),
    secondaryLabel: Color(0xFF445066),
    tertiaryLabel: Color(0xFF5A6578),
  );

  static HigColors of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

class HigTypography {
  static TextStyle mono({
    required Color color,
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.w500,
    double letterSpacing = 0.0,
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
    double fontSize = 54,
    FontWeight fontWeight = FontWeight.w800,
    double letterSpacing = -1.4,
    double height = 1.04,
  }) {
    return GoogleFonts.archivo(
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
    double letterSpacing = -0.5,
    double height = 1.18,
  }) {
    return GoogleFonts.archivo(
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
    );
  }
}

class AppleHigTheme {
  static ThemeData light() => _build(HigColors.light, Brightness.light);
  static ThemeData dark() => _build(HigColors.dark, Brightness.dark);

  static ThemeData _build(HigColors c, Brightness brightness) {
    final base = ThemeData(brightness: brightness, useMaterial3: true);
    final publicSans = GoogleFonts.publicSansTextTheme(base.textTheme).apply(
      bodyColor: c.label,
      displayColor: c.label,
    );
    final textTheme = publicSans.copyWith(
      displayLarge: HigTypography.display(color: c.label, fontSize: 48),
      displayMedium: HigTypography.display(color: c.label, fontSize: 38),
      headlineLarge: HigTypography.heading(color: c.label, fontSize: 30),
      headlineMedium: HigTypography.heading(color: c.label, fontSize: 24),
      headlineSmall: HigTypography.heading(color: c.label, fontSize: 20),
      titleLarge: HigTypography.heading(color: c.label, fontSize: 18),
      titleMedium: publicSans.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: c.label,
      ),
    );

    return base.copyWith(
      scaffoldBackgroundColor: c.canvas,
      canvasColor: c.canvas,
      dividerColor: c.separator,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: c.accent,
        onPrimary: Colors.white,
        secondary: c.emerald,
        onSecondary: Colors.white,
        error: c.red,
        onError: Colors.white,
        surface: c.cardSolid,
        onSurface: c.label,
      ),
      textTheme: textTheme,
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: brightness,
        primaryColor: c.accent,
        scaffoldBackgroundColor: c.canvas,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.canvas,
        surfaceTintColor: Colors.transparent,
        foregroundColor: c.label,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.archivo(
          color: c.label,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        shape: Border(
          bottom: BorderSide(color: c.separator, width: 1.0),
        ),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: WidgetStateProperty.all(5),
        radius: const Radius.circular(99),
        thumbColor: WidgetStateProperty.all(c.borderHover),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.accent,
        selectionColor: c.accent.withValues(alpha: 0.22),
        selectionHandleColor: c.accent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.cardSolid,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        hintStyle: GoogleFonts.publicSans(
          color: c.tertiaryLabel,
          fontSize: 14.5,
        ),
        labelStyle: GoogleFonts.publicSans(
          color: c.secondaryLabel,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        prefixIconColor: c.secondaryLabel,
        suffixIconColor: c.secondaryLabel,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: c.separator, width: 1.0),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: c.separator, width: 1.0),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: c.accent, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: c.red, width: 1.2),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.cardSolid,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: c.separator, width: 1.0),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.brandInk,
        contentTextStyle: GoogleFonts.publicSans(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}
