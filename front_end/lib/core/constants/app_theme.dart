import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ── APP COLORS ────────────────────────────────────────────────────────────────

class AppColors {
  static const background  = Color(0xFF0D1B2A);
  static const surface     = Color(0xFF132335);
  static const card        = Color(0xFF1A3045);
  static const primary     = Color(0xFF0A84FF);
  static const secondary   = Color(0xFF00C9FF);
  static const hydrated    = Color(0xFF00D77A);
  static const warning     = Color(0xFFFFB347);
  static const dehydrated  = Color(0xFFFF4757);
  static const textPrimary = Color(0xFFEEF2FF);
  static const textMuted   = Color(0xFF8CA0B8);
  static const border      = Color(0xFF243B55);
}

// ── THEME ─────────────────────────────────────────────────────────────────────

ThemeData buildAppTheme() {
  final base = GoogleFonts.poppinsTextTheme();
  return ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.primary,
      secondary: AppColors.secondary,
      surface: AppColors.surface,
      error: AppColors.dehydrated,
    ),
    textTheme: base.apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      foregroundColor: AppColors.textPrimary,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.symmetric(vertical: 18),
        textStyle: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      hintStyle: const TextStyle(color: AppColors.textMuted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
    ),
    cardTheme: CardThemeData(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border, width: 0.5),
      ),
      elevation: 0,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.surface,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: AppColors.textMuted,
      type: BottomNavigationBarType.fixed,
    ),
  );
}

// ── STATUS HELPERS ────────────────────────────────────────────────────────────

Color statusColor(String? status) {
  switch (status) {
    case 'Hydrated':
      return AppColors.hydrated;
    case 'Warning':
      return AppColors.warning;
    case 'Dehydrated':
      return AppColors.dehydrated;
    default:
      return AppColors.textMuted;
  }
}

IconData statusIcon(String? status) {
  switch (status) {
    case 'Hydrated':
      return Icons.check_circle_rounded;
    case 'Warning':
      return Icons.warning_rounded;
    case 'Dehydrated':
      return Icons.cancel_rounded;
    default:
      return Icons.help_outline_rounded;
  }
}
