// lib/app_theme.dart
//
// Satu sumber kebenaran untuk semua warna aplikasi GuessInChat.
// Palet "War Diary": kertas krem, tinta navy, kayu gelap, sage & bata.
// Nama token SAMA dengan versi lama (teal), hanya nilainya yang diganti,
// sehingga semua layar ikut berubah tanpa edit kode.
//
// Butuh dependency: google_fonts.
//
// Cara pakai:
//   import 'package:guessinchat/app_theme.dart';
//   color: AppTheme.primary

import 'package:flutter/material.dart';
import 'theme/app_fonts.dart';

abstract class AppTheme {
  // ── Brand: tinta navy (dulu teal) ────────────────────────
  static const Color primary = Color(0xFF26306B); // tinta utama
  static const Color primaryLight = Color(0xFF3A4690); // highlight / gradient atas
  static const Color primaryDark = Color(0xFF1B2352); // gradient bawah / pressed
  static const Color primaryDeep = Color(0xFF121842); // teks di atas kertas

  // ── Surface & Background: kertas ─────────────────────────
  static const Color background = Color(0xFFE9E2D0);
  static const Color surface = Color(0xFFF3EEDF);
  static const Color surfaceAlt = Color(0xFFEFE8D5);
  static const Color surfaceSubtle = Color(0xFFE3DAC2);

  // ── Text ─────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF2A2622);
  static const Color textSecondary = Color(0xFF5E5547);
  static const Color textHint = Color(0xFF6E6558);
  static const Color textMuted = Color(0xFFA59B86);
  static const Color textDark = Color(0xFF1F1B16);

  // ── Border & Divider ─────────────────────────────────────
  static const Color border = Color(0xFFC9BDA3);
  static const Color borderFocus = Color(0xFF26306B);

  // ── Semantic ─────────────────────────────────────────────
  static const Color success = Color(0xFF4F7A45);
  static const Color successLight = Color(0xFFDCE6C8);
  static const Color successMid = Color(0xFF3F6637);
  static const Color error = Color(0xFF9E4B3E);
  static const Color errorLight = Color(0xFFF2DDD6);
  static const Color errorDark = Color(0xFF7A3328);
  static const Color warning = Color(0xFFB8741A);
  static const Color warningLight = Color(0xFFF3E3C4);
  static const Color warningAmber = Color(0xFFC9962B);
  static const Color warningBrown = Color(0xFF8A5A14);
  static const Color online = Color(0xFF5E8A55);
  static const Color onlineLight = Color(0xFF8FB584);

  // ── Avatar Palette ────────────────────────────────────────
  static const List<Color> avatarColors = [
    Color(0xFF26306B),
    Color(0xFF5E8A55),
    Color(0xFF9E4B3E),
    Color(0xFFB8741A),
    Color(0xFF4A6B7C),
    Color(0xFF7A5C7A),
    Color(0xFF8A7358),
    Color(0xFF3F6637),
    Color(0xFFC98A7E),
    Color(0xFF5A5E8A),
  ];

  // ── Misc UI Colors ────────────────────────────────────────
  static const Color orange = Color(0xFFB85C2A);
  static const Color orangeLight = Color(0xFFD27A45);
  static const Color sky = Color(0xFF4A7C99);
  static const Color emerald = Color(0xFF5E8A55);
  static const Color tealGreen = Color(0xFF4F8A7D);
  static const Color cyan = Color(0xFF5B8FA0);
  static const Color pink = Color(0xFFB5707F);
  static const Color slateIndigo = Color(0xFF5A5E8A);
  static const Color indigoDeep = Color(0xFF3A3F75);
  static const Color purple = Color(0xFF7A5C8A);

  // ── Disabled / Inactive ───────────────────────────────────
  static const Color disabled = Color(0xFFD3C9AF);
  static const Color disabledText = Color(0xFF8A806E);

  // ── Shadow helpers ────────────────────────────────────────
  static const Color shadow = Color(0xFF000000);

  // ── Podium / Dark screen: kayu gelap ──────────────────────
  static const Color podiumBg = Color(0xFF1E1610);
  static const Color podiumBgMid = Color(0xFF2B2118);
  static const Color podiumBgAlt = Color(0xFF3A2D20);

  // ── Quiz Arena ─────────────────────────────────────────────
  static const Color quizInk = Color(0xFF2B2118);
  static const Color quizInkMid = Color(0xFF4A3828);
  static const Color quizGold = Color(0xFFD9AA59);
  static const Color quizGoldDeep = Color(0xFFB8741A);
  static const Color quizBlue = Color(0xFF26306B);
  static const Color quizViolet = Color(0xFF5A5E8A);
  static const Color quizBg = Color(0xFFE9E2D0);
  static const Color quizPanel = Color(0xFFF3EEDF);
  static const Color quizPanelAlt = Color(0xFFEFE8D5);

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
    colors: [Color(0xFFEFE9D8), Color(0xFFE9E2D0), Color(0xFFE3DAC2)],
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

  // ── ThemeData ─────────────────────────────────────────────
  // Font: Barlow (isi), Barlow Condensed (judul & tombol).
  // Parameter `typography` tetap diterima agar pemanggil lama tidak rusak.
  static ThemeData createTheme(TextTheme typography) {
    final body = typography.apply(fontFamily: AppFonts.body);
    final cond = typography.apply(fontFamily: AppFonts.heading);
    TextStyle? c(TextStyle? s, [FontWeight w = FontWeight.w600]) =>
        s?.copyWith(fontWeight: w);

    final text = body
        .copyWith(
      displayLarge: c(cond.displayLarge, FontWeight.w800),
      displayMedium: c(cond.displayMedium, FontWeight.w800),
      displaySmall: c(cond.displaySmall, FontWeight.w800),
      headlineLarge: c(cond.headlineLarge, FontWeight.w800),
      headlineMedium: c(cond.headlineMedium, FontWeight.w700),
      headlineSmall: c(cond.headlineSmall, FontWeight.w700),
      titleLarge: c(cond.titleLarge, FontWeight.w700),
      titleMedium: c(cond.titleMedium),
      titleSmall: c(cond.titleSmall),
      labelLarge: c(cond.labelLarge, FontWeight.w700),
      labelMedium: c(cond.labelMedium),
      labelSmall: c(cond.labelSmall),
    )
        .apply(bodyColor: textPrimary, displayColor: textPrimary);

    final condLabel = TextStyle(fontFamily: AppFonts.heading,
      fontSize: 17,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.3,
    );
    TextStyle typed({double? fontSize, Color? color, double? height}) => TextStyle(
      fontFamily: AppFonts.typed, fontSize: fontSize, color: color, height: height,
    );

    const radius3 = BorderRadius.all(Radius.circular(3));
    OutlineInputBorder inputBorder(Color c, [double w = 1.2]) =>
        OutlineInputBorder(
          borderRadius: radius3,
          borderSide: BorderSide(color: c, width: w),
        );

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.light,
      ).copyWith(
        primary: primary,
        onPrimary: surface,
        secondary: quizGold,
        onSecondary: textDark,
        surface: surface,
        onSurface: textPrimary,
        error: error,
        onError: surface,
        outline: border,
        outlineVariant: border,
      ),
      textTheme: text,
      dividerTheme: DividerThemeData(
        color: border.withValues(alpha: 0.8),
        thickness: 1,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: primary),
      iconTheme: const IconThemeData(color: primary),
      appBarTheme: AppBarTheme(
        backgroundColor: quizInk,
        foregroundColor: const Color(0xFFF3EEDF),
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(fontFamily: AppFonts.heading,
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: const Color(0xFFF3EEDF),
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 2,
        shadowColor: shadow,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(4)),
          side: BorderSide(color: Color(0xFF8A7358), width: 1.2),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(6)),
          side: BorderSide(color: Color(0xFF8A7358), width: 1.5),
        ),
        titleTextStyle: TextStyle(fontFamily: AppFonts.heading,
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: textPrimary,
        ),
        contentTextStyle: typed(fontSize: 13, color: textSecondary, height: 1.5),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: background,
        modalBackgroundColor: background,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: Color(0xFF8A7358),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
          side: BorderSide(color: Color(0xFF8A7358), width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: quizInk,
        contentTextStyle: TextStyle(fontFamily: AppFonts.body,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: const Color(0xFFF3EEDF),
        ),
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: radius3),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: const BoxDecoration(
          color: quizInk,
          borderRadius: radius3,
        ),
        textStyle: typed(fontSize: 12, color: const Color(0xFFF3EEDF)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          backgroundColor: primary,
          foregroundColor: surface,
          disabledBackgroundColor: disabled,
          disabledForegroundColor: disabledText,
          textStyle: condLabel,
          shape: const RoundedRectangleBorder(borderRadius: radius3),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: primary,
          foregroundColor: surface,
          disabledBackgroundColor: disabled,
          disabledForegroundColor: disabledText,
          textStyle: condLabel,
          shape: const RoundedRectangleBorder(borderRadius: radius3),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          side: const BorderSide(color: Color(0xFF8A7358), width: 1.2),
          foregroundColor: primary,
          textStyle: condLabel,
          shape: const RoundedRectangleBorder(borderRadius: radius3),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: primary,
          textStyle: condLabel.copyWith(fontSize: 16),
          shape: const RoundedRectangleBorder(borderRadius: radius3),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: successLight,
        side: const BorderSide(color: Color(0xFF8A7358), width: 1.2),
        labelStyle: condLabel.copyWith(fontSize: 15, color: textPrimary),
        shape: const RoundedRectangleBorder(borderRadius: radius3),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        labelStyle: typed(fontSize: 13, color: textSecondary),
        hintStyle: typed(fontSize: 13, color: textHint),
        errorStyle: typed(fontSize: 11.5, color: error),
        border: inputBorder(const Color(0xFF8A7358)),
        enabledBorder: inputBorder(const Color(0xFF8A7358)),
        focusedBorder: inputBorder(primary, 2),
        errorBorder: inputBorder(error),
        focusedErrorBorder: inputBorder(error, 2),
      ),
    );
  }
}