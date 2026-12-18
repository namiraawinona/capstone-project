import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Brand Colors from Clarity Connect Design System
  static const Color primary = Color(0xFFBB0020);
  static const Color primaryLight = Color(0xFFEE2737);
  static const Color primaryContainer = Color(0xFFE41E31);
  static const Color primarySoft = Color(0xFFFFF1F2);
  static const Color primaryFixed = Color(0xFFFFDAD7);

  // Background & Surfaces
  static const Color background = Color(0xFFF9F9FF); // Calm Canvas
  static const Color surface = Color(0xFFF9F9FF);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF1F3FF);
  static const Color surfaceContainer = Color(0xFFE9EDFF);
  static const Color surfaceContainerHigh = Color(0xFFE1E8FD);

  // Status & Accents
  static const Color success = Color(0xFF10B981);
  static const Color successContainer = Color(0xFF00855B);
  static const Color successSoft = Color(0xFFECFDF5);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningSoft = Color(0xFFFFFBEB);
  static const Color error = Color(0xFFBA1A1A);
  static const Color errorSoft = Color(0xFFFEF2F2);

  // Text & Outline Colors
  static const Color textPrimary = Color(0xFF141B2B);
  static const Color textSecondary = Color(0xFF5D3F3D);
  static const Color textMuted = Color(0xFF655C5D);
  static const Color outline = Color(0xFFE5E7EB);
  static const Color outlineVariant = Color(0xFFE6BDBA);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: primary,
        onPrimary: Colors.white,
        secondary: Color(0xFF655C5D),
        onSecondary: Colors.white,
        error: error,
        onError: Colors.white,
        surface: surface,
        onSurface: textPrimary,
      ),
      scaffoldBackgroundColor: background,
      textTheme: GoogleFonts.plusJakartaSansTextTheme(),
      appBarTheme: AppBarTheme(
        backgroundColor: surfaceWhite,
        foregroundColor: textPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceWhite,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: outline, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
