import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AeroColors {
  static const Color deepOcean = Color(0xFF042A49);
  static const Color skyMid = Color(0xFF0A66A6);
  static const Color aquaBright = Color(0xFF1CC8EE);
  static const Color mintFresh = Color(0xFF2CE68B);
  static const Color glassBorder = Color(0x70FFFFFF);
  static const Color glassFillTop = Color(0x52FFFFFF);
  static const Color glassFillBottom = Color(0x1CFFFFFF);
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Color(0xD9E6F7FF);
  static const Color textMuted = Color(0x99CBE8FF);
  static const Color errorRed = Color(0xFFFF6B6B);
}

class AeroTheme {
  static ThemeData get theme {
    final baseText =
        GoogleFonts.plusJakartaSansTextTheme(ThemeData.dark().textTheme);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: Colors.transparent,
      primaryColor: AeroColors.aquaBright,
      colorScheme: const ColorScheme.dark(
        primary: AeroColors.aquaBright,
        secondary: AeroColors.mintFresh,
        surface: Color(0xFF0A4D7C),
        onPrimary: Color(0xFF02263E),
        onSurface: Colors.white,
      ),
      textTheme: baseText.copyWith(
        headlineSmall: baseText.headlineSmall?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w800,
        ),
        titleLarge: baseText.titleLarge?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w800,
        ),
        bodyMedium: baseText.bodyMedium?.copyWith(
          color: AeroColors.textSecondary,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: Colors.white,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xE60B4F7D),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }
}
