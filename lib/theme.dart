import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'models/additive.dart';
import 'models/score_level.dart';

/// All the colors of the app in one place.
/// Only solid colors: no gradients anywhere.
class AppColors {
  // Light mode
  static const background = Color(0xFFF6F4EF); // warm paper
  static const ink = Color(0xFF141414); // almost black text
  static const surface = Color(0xFFECE9E1); // cards = slightly darker paper
  static const divider = Color(0xFFD9D5CB);
  static const muted = Color(0xFF6B6862); // secondary text

  // Dark mode (high contrast)
  static const darkBackground = Color(0xFF0E0E0E);
  static const darkText = Color(0xFFF2F2F2);
  static const darkSurface = Color(0xFF1B1B1B);
  static const darkDivider = Color(0xFF333333);
  static const darkMuted = Color(0xFFB5B5B5);

  // Score colors
  static const excellent = Color(0xFF2F6B3A);
  static const good = Color(0xFF7A9A3A);
  static const poor = Color(0xFFD08A2E);
  static const bad = Color(0xFFB23A2E);

  // Macro colors (food search bars, Gym macro ring). Solid, warm tones.
  static const protein = Color(0xFF2F6B3A); // deep green
  static const carbs = Color(0xFFC79A2B); // mustard
  static const fat = Color(0xFF9C5536); // terracotta

  /// Returns the color that matches a score level.
  static Color forLevel(ScoreLevel level) {
    switch (level) {
      case ScoreLevel.excellent:
        return excellent;
      case ScoreLevel.good:
        return good;
      case ScoreLevel.poor:
        return poor;
      case ScoreLevel.bad:
        return bad;
    }
  }

  /// Color of an additive / ingredient risk level.
  static Color forRisk(Risk risk) {
    switch (risk) {
      case Risk.none:
        return excellent;
      case Risk.limited:
        return good;
      case Risk.moderate:
        return poor;
      case Risk.high:
        return bad;
    }
  }

  /// Shortcut: color for a score between 0 and 100.
  static Color forScore(int score) => forLevel(ScoreLevel.fromScore(score));
}

/// Builds the light and dark themes.
/// Fonts: Fraunces (headings), IBM Plex Sans (body), IBM Plex Mono (numbers),
/// Noto Naskh Arabic (everything when the app is in Arabic).
class AppTheme {
  static ThemeData light({bool arabic = false}) =>
      _build(Brightness.light, arabic);

  static ThemeData dark({bool arabic = false}) =>
      _build(Brightness.dark, arabic);

  /// Monospace style used for scores and numbers.
  static TextStyle mono({
    double size = 14,
    FontWeight weight = FontWeight.w500,
    Color? color,
  }) {
    return GoogleFonts.ibmPlexMono(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: 1.0,
    );
  }

  static ThemeData _build(Brightness brightness, bool arabic) {
    final isDark = brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : AppColors.background;
    final text = isDark ? AppColors.darkText : AppColors.ink;
    final surface = isDark ? AppColors.darkSurface : AppColors.surface;
    final divider = isDark ? AppColors.darkDivider : AppColors.divider;
    final muted = isDark ? AppColors.darkMuted : AppColors.muted;

    // Headings use a serif, body uses a sans-serif.
    // Arabic has its own font because Fraunces/Plex have no Arabic letters.
    TextStyle heading(double size, FontWeight w) => arabic
        ? GoogleFonts.notoNaskhArabic(
            fontSize: size,
            fontWeight: w,
            color: text,
            height: 1.3,
          )
        : GoogleFonts.fraunces(
            fontSize: size,
            fontWeight: w,
            color: text,
            height: 1.1,
            letterSpacing: -0.5,
          );
    TextStyle body(double size, FontWeight w, Color c) => arabic
        ? GoogleFonts.notoNaskhArabic(fontSize: size, fontWeight: w, color: c)
        : GoogleFonts.ibmPlexSans(fontSize: size, fontWeight: w, color: c);

    final textTheme = TextTheme(
      displayLarge: heading(56, FontWeight.w600),
      displayMedium: heading(44, FontWeight.w600),
      displaySmall: heading(36, FontWeight.w600),
      headlineLarge: heading(32, FontWeight.w600),
      headlineMedium: heading(28, FontWeight.w600),
      headlineSmall: heading(24, FontWeight.w600),
      titleLarge: heading(20, FontWeight.w600),
      titleMedium: body(16, FontWeight.w600, text),
      titleSmall: body(14, FontWeight.w600, text),
      bodyLarge: body(16, FontWeight.w400, text),
      bodyMedium: body(14, FontWeight.w400, text),
      bodySmall: body(12, FontWeight.w400, muted),
      labelLarge: body(15, FontWeight.w600, text),
      labelMedium: body(13, FontWeight.w500, muted),
      labelSmall: body(11, FontWeight.w600, muted),
    );

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: text, // buttons are ink colored
      onPrimary: bg,
      secondary: AppColors.excellent,
      onSecondary: Colors.white,
      error: AppColors.bad,
      onError: Colors.white,
      surface: bg,
      onSurface: text,
      surfaceContainerHighest: surface,
      surfaceContainer: surface,
      outline: divider,
      outlineVariant: divider,
      onSurfaceVariant: muted,
    );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bg,
      textTheme: textTheme,
      dividerTheme: DividerThemeData(color: divider, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: heading(22, FontWeight.w600),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: bg,
        shape: const RoundedRectangleBorder(),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: shape,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: text,
          foregroundColor: bg,
          minimumSize: const Size.fromHeight(54),
          shape: shape,
          textStyle: body(16, FontWeight.w600, bg),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          minimumSize: const Size.fromHeight(54),
          side: BorderSide(color: text),
          shape: shape,
          textStyle: body(16, FontWeight.w600, text),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: text,
          textStyle: body(14, FontWeight.w600, text),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        labelStyle: body(14, FontWeight.w400, muted),
        prefixIconColor: muted,
        suffixIconColor: muted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: text),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.bad),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: text,
        contentTextStyle: body(14, FontWeight.w500, bg),
        behavior: SnackBarBehavior.floating,
        shape: shape,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: bg,
        indicatorColor: surface,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStatePropertyAll(body(12, FontWeight.w600, text)),
        iconTheme: WidgetStatePropertyAll(IconThemeData(color: text)),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: text,
        titleTextStyle: body(16, FontWeight.w500, text),
        subtitleTextStyle: body(13, FontWeight.w400, muted),
      ),
    );
  }
}
