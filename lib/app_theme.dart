// lib/app_theme.dart
//
// Satu sumber kebenaran untuk semua warna aplikasi GuessInChat.
// Diekstrak langsung dari logo resmi (teal palette).
//
// Cara pakai:
//   import 'package:guessinchat/app_theme.dart';
//   color: AppTheme.primary

import 'package:flutter/material.dart';

abstract class AppTheme {
  // ── Teal Palette — Brand Colors ──────────────────────────
  static const Color primary = Color(0xFF2B9AA1); // teal utama
  static const Color primaryLight = Color(
    0xFF37B1B6,
  ); // highlight / gradient atas
  static const Color primaryDark = Color(
    0xFF1A7A80,
  ); // gradient bawah / pressed
  static const Color primaryDeep = Color(0xFF0F5F65); // text on light bg

  // ── Surface & Background ─────────────────────────────────
  static const Color background = Color(0xFFF8F9FB);
  static const Color surface = Colors.white;
  static const Color surfaceAlt = Color(0xFFF0FAFA);
  static const Color surfaceSubtle = Color(0xFFF1F5F9);

  // ── Text ─────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF1E2C2D);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textHint = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFFCBD5E1);
  static const Color textDark = Color(0xFF1E293B);

  // ── Border & Divider ─────────────────────────────────────
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderFocus = Color(0xFF2B9AA1);

  // ── Semantic ─────────────────────────────────────────────
  static const Color success = Color(0xFF16A34A);
  static const Color successLight = Color(0xFFDCFCE7);
  static const Color successMid = Color(0xFF15803D);
  static const Color error = Color(0xFFE11D48);
  static const Color errorLight = Color(0xFFFFF1F2);
  static const Color errorDark = Color(0xFFBE123C);
  static const Color warning = Color(0xFFD97706);
  static const Color warningLight = Color(0xFFFFF7ED);
  static const Color warningAmber = Color(0xFFF59E0B);
  static const Color warningBrown = Color(0xFFB45309);
  static const Color online = Color(0xFF22C55E);
  static const Color onlineLight = Color(0xFF4ADE80);

  // ── Avatar Palette ────────────────────────────────────────
  static const List<Color> avatarColors = [
    Color(0xFF2B9AA1),
    Color(0xFF1A7A80),
    Color(0xFF0EA5E9),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
    Color(0xFFEC4899),
    Color(0xFF14B8A6),
    Color(0xFFF97316),
    Color(0xFF6366F1),
  ];

  // ── Misc UI Colors ────────────────────────────────────────
  static const Color orange = Color(0xFFEA580C);
  static const Color orangeLight = Color(0xFFF97316);
  static const Color sky = Color(0xFF0EA5E9);
  static const Color emerald = Color(0xFF10B981);
  static const Color tealGreen = Color(0xFF14B8A6);
  static const Color cyan = Color(0xFF06B6D4);
  static const Color pink = Color(0xFFEC4899);
  static const Color slateIndigo = Color(0xFF6366F1);
  static const Color indigoDeep = Color(0xFF4338CA);
  static const Color purple = Color(0xFF8B5CF6);

  // ── Disabled / Inactive ───────────────────────────────────
  static const Color disabled = Color(
    0xFFE2E8F0,
  ); // bg tombol nonaktif (≈ grey.shade200)
  static const Color disabledText = Color(
    0xFFB0BEC5,
  ); // teks tombol nonaktif (≈ grey.shade400)

  // ── Shadow helpers ────────────────────────────────────────
  // Gunakan withValues(alpha: ...) pada konstanta ini untuk box shadow
  static const Color shadow = Color(
    0xFF000000,
  ); // Colors.black — untuk boxShadow

  // ── Podium / Dark screen ──────────────────────────────────
  static const Color podiumBg = Color(0xFF0F0A2E);
  static const Color podiumBgMid = Color(0xFF1A0A3E);
  static const Color podiumBgAlt = Color(0xFF0D1B4B);

  // ── Quiz Arena Polish v8 ───────────────────────────────────
  // Palet tambahan untuk nuansa game-show/kuis yang tetap lembut.
  static const Color quizInk = Color(0xFF082F34);
  static const Color quizInkMid = Color(0xFF0B4247);
  static const Color quizGold = Color(0xFFFFC857);
  static const Color quizGoldDeep = Color(0xFFF97316);
  static const Color quizBlue = Color(0xFF2563EB);
  static const Color quizViolet = Color(0xFF7C3AED);
  static const Color quizBg = Color(0xFFF3F7FF);
  static const Color quizPanel = Color(0xFFFFFFFF);
  static const Color quizPanelAlt = Color(0xFFF8FCFF);

  static const LinearGradient quizArenaGradient = LinearGradient(
    colors: [quizInk, quizInkMid, primaryDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient quizGoldGradient = LinearGradient(
    colors: [quizGold, quizGoldDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient quizSoftBackground = LinearGradient(
    colors: [Color(0xFFF7FAFF), Color(0xFFF3F8FB), Color(0xFFEEF7F7)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ── Gradients ────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryLight, primaryDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient primaryGradientV = LinearGradient(
    colors: [primaryLight, primary],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  static const LinearGradient streakGradient = LinearGradient(
    colors: [warning, error],
  );
  static const LinearGradient botBannerGradient = LinearGradient(
    colors: [primaryLight, primaryDark],
  );
  static ThemeData createTheme(TextTheme typography) => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: const Color(0xFFF5F7F5),
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF147D78),
      primary: const Color(0xFF147D78),
      secondary: const Color(0xFFD9AA59),
      surface: Colors.white,
    ),
    textTheme: typography.apply(
      bodyColor: const Color(0xFF16343A),
      displayColor: const Color(0xFF16343A),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Color(0xFF16343A),
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        textStyle: TextStyle(
          fontFamily: typography.labelLarge?.fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        side: const BorderSide(color: Color(0xFFD9E4E2)),
        foregroundColor: const Color(0xFF147D78),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: const Color(0xFF147D78),
        textStyle: TextStyle(
          fontFamily: typography.labelLarge?.fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF9FBFA),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      labelStyle: const TextStyle(fontSize: 13, color: Color(0xFF63777C)),
      hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF809293)),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFDCE6E3)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF147D78), width: 1.5),
      ),
    ),
  );
}
