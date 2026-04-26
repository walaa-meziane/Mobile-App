import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ── DARK COLORS ───────────────────────────────────────────────────────────────
class DarkColors {
  static const background  = Color(0xFF0D1B2A);
  static const surface     = Color(0xFF132335);
  static const card        = Color(0xFF1A3045);
  static const border      = Color(0xFF243B55);
  static const textPrimary = Color(0xFFEEF2FF);
  static const textMuted   = Color(0xFF8CA0B8);
}

// ── LIGHT COLORS ──────────────────────────────────────────────────────────────
class LightColors {
  static const background  = Color(0xFFE8F7FE); // Sky Lightest
  static const surface     = Color(0xFFFFFFFF); // Pure white
  static const card        = Color(0xFFFFFFFF); // White cards
  static const border      = Color(0xFFACECFA); // Sky Light — your color
  static const textPrimary = Color(0xFF1E3A5F); // Navy Text
  static const textMuted   = Color(0xFF6B8299); // Gray-blue text

  // ── Sky palette (للـ gradients والـ accents) ──
  static const skyLight    = Color(0xFFACECFA); // Light accent
  static const skyMedium   = Color(0xFF7DD3F0); // Medium accent
  static const skyPrimary  = Color(0xFF50AFCC); // Primary button
  static const skyDeep     = Color(0xFF2A8BAD); // Deep accent
}

// ── SHARED COLORS (same in both modes) ───────────────────────────────────────
// ── SHARED COLORS (theme-aware) ──────────────────────────────────────────────
class AppColors {
  // ═══════════════════════════════════════════════════════════════════════════
  // 🎨 DARK MODE primary colors (الأزرق الغامق)
  // ═══════════════════════════════════════════════════════════════════════════
  static const primary     = Color(0xFF0A84FF); // Dark mode primary
  static const secondary   = Color(0xFF00C9FF); // Dark mode secondary

  // ═══════════════════════════════════════════════════════════════════════════
  // 🎨 LIGHT MODE primary colors (السماوي - ألوانك الجديدة)
  // ═══════════════════════════════════════════════════════════════════════════
  static const lightPrimary   = Color(0xFF50AFCC); // سماوي أساسي
  static const lightSecondary = Color(0xFF7DD3F0); // سماوي فاتح

  // ═══════════════════════════════════════════════════════════════════════════
  // 🎨 Status colors (نفس الألوان في الوضعين)
  // ═══════════════════════════════════════════════════════════════════════════
  static const hydrated    = Color(0xFF00D77A);
  static const warning     = Color(0xFFFFB347);
  static const dehydrated  = Color(0xFFFF4757);

  // ═══════════════════════════════════════════════════════════════════════════
  // 📌 Static defaults (للـ const constructors — تستعمل ألوان Dark افتراضياً)
  // ═══════════════════════════════════════════════════════════════════════════
  static const background  = DarkColors.background;
  static const surface     = DarkColors.surface;
  static const card        = DarkColors.card;
  static const border      = DarkColors.border;
  static const textPrimary = DarkColors.textPrimary;
  static const textMuted   = DarkColors.textMuted;

  // ═══════════════════════════════════════════════════════════════════════════
  // 🔄 DYNAMIC helpers (تتغير حسب الثيم — استعمليها مع BuildContext)
  // ═══════════════════════════════════════════════════════════════════════════

  static Color primaryOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? primary
          : lightPrimary;

  static Color secondaryOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? secondary
          : lightSecondary;

  static Color backgroundOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? DarkColors.background
          : LightColors.background;

  static Color surfaceOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? DarkColors.surface
          : LightColors.surface;

  static Color cardOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? DarkColors.card
          : LightColors.card;

  static Color borderOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? DarkColors.border
          : LightColors.border;

  static Color textPrimaryOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? DarkColors.textPrimary
          : LightColors.textPrimary;

  static Color textMutedOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? DarkColors.textMuted
          : LightColors.textMuted;

  // ═══════════════════════════════════════════════════════════════════════════
  // 🌈 Gradient helper (للأزرار والـ hero sections)
  // ═══════════════════════════════════════════════════════════════════════════
  static LinearGradient primaryGradientOf(BuildContext context) {
    if (Theme.of(context).brightness == Brightness.dark) {
      return const LinearGradient(
        colors: [primary, secondary],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    }
    return const LinearGradient(
      colors: [lightSecondary, lightPrimary], // #7DD3F0 → #50AFCC
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }
}

// ── DARK THEME ────────────────────────────────────────────────────────────────
ThemeData buildDarkTheme() {
  final base = GoogleFonts.poppinsTextTheme();
  return ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: DarkColors.background,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.primary,
      secondary: AppColors.secondary,
      surface: DarkColors.surface,
      error: AppColors.dehydrated,
    ),
    textTheme: base.apply(
      bodyColor: DarkColors.textPrimary,
      displayColor: DarkColors.textPrimary,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      foregroundColor: DarkColors.textPrimary,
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
      fillColor: DarkColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: DarkColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: DarkColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      hintStyle: const TextStyle(color: DarkColors.textMuted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
    ),
    cardTheme: CardThemeData(
      color: DarkColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: DarkColors.border, width: 0.5),
      ),
      elevation: 0,
    ),
  );
}

// ── LIGHT THEME ───────────────────────────────────────────────────────────────
ThemeData buildLightTheme() {
  final base = GoogleFonts.poppinsTextTheme();
  return ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: LightColors.background,
    colorScheme: const ColorScheme.light(
      primary: AppColors.lightPrimary,      // ← CHANGED: سماوي بدل أزرق
      secondary: AppColors.lightSecondary,  // ← CHANGED: سماوي فاتح
      surface: LightColors.surface,
      error: AppColors.dehydrated,
    ),
    textTheme: base.apply(
      bodyColor: LightColors.textPrimary,
      displayColor: LightColors.textPrimary,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: LightColors.surface,
      elevation: 0,
      foregroundColor: LightColors.textPrimary,
      shadowColor: Color(0x1A50AFCC),        // ← CHANGED: ظل سماوي خفيف
      surfaceTintColor: Colors.transparent,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.lightPrimary,  // ← CHANGED: أزرار سماوية
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.symmetric(vertical: 18),
        textStyle: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: LightColors.surface,          // ← CHANGED: أبيض بدل background
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: LightColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: LightColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.lightPrimary, width: 2), // ← CHANGED
      ),
      hintStyle: const TextStyle(color: LightColors.textMuted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
    ),
    cardTheme: CardThemeData(
      color: LightColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: LightColors.border, width: 0.8),
      ),
      elevation: 0,
    ),
  );
}
// ── STATUS HELPERS ────────────────────────────────────────────────────────────
Color statusColor(String? status) {
  switch (status) {
    // English
    case 'Hydrated':      return AppColors.hydrated;
    case 'Warning':       return AppColors.warning;
    case 'Dehydrated':    return AppColors.dehydrated;
    // French
    case 'Hydrat\u00e9':  return AppColors.hydrated;
    case 'Avertissement': return AppColors.warning;
    case 'D\u00e9shydrat\u00e9': return AppColors.dehydrated;
    // Arabic
    case '\u0645\u0631\u0637\u0628':  return AppColors.hydrated;
    case '\u062a\u062d\u0630\u064a\u0631': return AppColors.warning;
    case '\u062c\u0627\u0641':         return AppColors.dehydrated;
    default:              return const Color(0xFF8CA0B8);
  }
}

IconData statusIcon(String? status) {
  switch (status) {
    // English
    case 'Hydrated':      return Icons.check_circle_rounded;
    case 'Warning':       return Icons.warning_rounded;
    case 'Dehydrated':    return Icons.cancel_rounded;
    // French
    case 'Hydrat\u00e9':  return Icons.check_circle_rounded;
    case 'Avertissement': return Icons.warning_rounded;
    case 'D\u00e9shydrat\u00e9': return Icons.cancel_rounded;
    // Arabic
    case '\u0645\u0631\u0637\u0628':  return Icons.check_circle_rounded;
    case '\u062a\u062d\u0630\u064a\u0631': return Icons.warning_rounded;
    case '\u062c\u0627\u0641':         return Icons.cancel_rounded;
    default:              return Icons.help_outline_rounded;
  }
}