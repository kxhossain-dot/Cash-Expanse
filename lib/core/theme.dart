import 'dart:io';
import 'package:flutter/material.dart';

class AppTheme {
  static const String primaryFont = 'NotoSansBengali';
  static const List<String> fallbackFonts = ['NotoSans', 'Nirmala UI'];

  static bool get _compact =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  static TextTheme _buildTextTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final bodyColor = isDark ? const Color(0xFFE2E8F0) : const Color(0xFF0F172A);
    final mutedColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
    final d = _compact ? -1.0 : 0.0;

    TextStyle style({
      required double size,
      required FontWeight weight,
      required double height,
      Color? color,
    }) {
      return TextStyle(
        fontFamily: primaryFont,
        fontFamilyFallback: fallbackFonts,
        fontSize: size + d,
        fontWeight: weight,
        height: height,
        letterSpacing: 0,
        color: color ?? bodyColor,
      );
    }

    return TextTheme(
      headlineLarge: style(size: 25, weight: FontWeight.w700, height: 1.38),
      headlineMedium: style(size: 21, weight: FontWeight.w700, height: 1.38),
      headlineSmall: style(size: 18, weight: FontWeight.w600, height: 1.38),
      titleLarge: style(size: 16.5, weight: FontWeight.w600, height: 1.4),
      titleMedium: style(size: 14.5, weight: FontWeight.w600, height: 1.42),
      titleSmall: style(size: 13.5, weight: FontWeight.w600, height: 1.42),
      bodyLarge: style(size: 14.5, weight: FontWeight.w400, height: 1.55),
      bodyMedium: style(size: 13.5, weight: FontWeight.w400, height: 1.55),
      bodySmall: style(size: 12, weight: FontWeight.w400, height: 1.5, color: mutedColor),
      labelLarge: style(size: 13.5, weight: FontWeight.w600, height: 1.38),
      labelMedium: style(size: 12, weight: FontWeight.w500, height: 1.38, color: mutedColor),
      labelSmall: style(size: 11, weight: FontWeight.w500, height: 1.38, color: mutedColor),
    );
  }

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0F766E),
      brightness: Brightness.light,
      primary: const Color(0xFF0F766E),
      secondary: const Color(0xFF2563EB),
      error: const Color(0xFFDC2626),
      surface: const Color(0xFFF8FAFC),
    );

    return ThemeData(
      useMaterial3: true,
      visualDensity: _compact ? VisualDensity.compact : VisualDensity.standard,
      brightness: Brightness.light,
      colorScheme: scheme,
      fontFamily: primaryFont,
      scaffoldBackgroundColor: Colors.transparent,
      textTheme: _buildTextTheme(Brightness.light),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: Colors.white.withValues(alpha: 0.80),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.92), width: 1.0),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: _compact,
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.88),
        contentPadding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: _compact ? 10 : 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF0F766E), width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: EdgeInsets.symmetric(horizontal: _compact ? 13 : 16, vertical: _compact ? 9 : 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(
            fontFamily: primaryFont,
            fontFamilyFallback: fallbackFonts,
            fontWeight: FontWeight.w600,
            height: 1.38,
            letterSpacing: 0,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.symmetric(horizontal: _compact ? 12 : 14, vertical: _compact ? 9 : 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(
            fontFamily: primaryFont,
            fontFamilyFallback: fallbackFonts,
            fontWeight: FontWeight.w600,
            height: 1.38,
            letterSpacing: 0,
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(
        dense: _compact,
        visualDensity: _compact ? VisualDensity.compact : VisualDensity.standard,
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF14B8A6),
      brightness: Brightness.dark,
      primary: const Color(0xFF2DD4BF),
      secondary: const Color(0xFF60A5FA),
      error: const Color(0xFFF87171),
      surface: const Color(0xFF0F172A),
    );

    return ThemeData(
      useMaterial3: true,
      visualDensity: _compact ? VisualDensity.compact : VisualDensity.standard,
      brightness: Brightness.dark,
      colorScheme: scheme,
      fontFamily: primaryFont,
      scaffoldBackgroundColor: Colors.transparent,
      textTheme: _buildTextTheme(Brightness.dark),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF1E293B).withValues(alpha: 0.74),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.12), width: 1.0),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: _compact,
        filled: true,
        fillColor: const Color(0xFF0F172A).withValues(alpha: 0.65),
        contentPadding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: _compact ? 10 : 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF2DD4BF), width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: EdgeInsets.symmetric(horizontal: _compact ? 13 : 16, vertical: _compact ? 9 : 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(
            fontFamily: primaryFont,
            fontFamilyFallback: fallbackFonts,
            fontWeight: FontWeight.w600,
            height: 1.38,
            letterSpacing: 0,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.symmetric(horizontal: _compact ? 12 : 14, vertical: _compact ? 9 : 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(
            fontFamily: primaryFont,
            fontFamilyFallback: fallbackFonts,
            fontWeight: FontWeight.w600,
            height: 1.38,
            letterSpacing: 0,
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(
        dense: _compact,
        visualDensity: _compact ? VisualDensity.compact : VisualDensity.standard,
      ),
    );
  }
}
