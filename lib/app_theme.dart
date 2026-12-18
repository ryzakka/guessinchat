import 'package:flutter/material.dart';
import 'theme/app_fonts.dart';

abstract class AppTheme {
  // ── Brand ────────────────────────
  static const Color primary = Color(0xFF5034C5); // tinta utama
  static const Color primaryLight = Color(
    0xFF8064F4,
  ); // highlight / gradient atas
  static const Color primaryDark = Color(
    0xFF3723A0,
  ); // gradient bawah / pressed
  static const Color primaryDeep = Color(0xFF201D49); // teks di atas kertas

  // ── Surface & Background ─────────────────────────
  static const Color background = Color(0xFFF0EFFF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceAlt = Color(0xFFF1F0FF);
  static const Color surfaceSubtle = Color(0xFFE8E6FA);

  // ── Text ─────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF211F48);
  static const Color textSecondary = Color(0xFF514E73);
  static const Color textHint = Color(0xFF656283);
  static const Color textMuted = Color(0xFF837FA4);
  static const Color textDark = Color(0xFF191631);

  // ── Border & Divider ─────────────────────────────────────
  static const Color border = Color(0xFFCECAEB);
  static const Color borderFocus = Color(0xFF5034C5);

  // ── Semantic ─────────────────────────────────────────────
  static const Color success = Color(0xFF087A61);
  static const Color successLight = Color(0xFFCEF8EB);
  static const Color successMid = Color(0xFF08624E);
  static const Color error = Color(0xFFBA2351);
  static const Color errorLight = Color(0xFFFFE2EB);
  static const Color errorDark = Color(0xFF8B153E);
  static const Color warning = Color(0xFFA55B06);
  static const Color warningLight = Color(0xFFF3E3C4);
  static const Color warningAmber = Color(0xFFC9962B);
  static const Color warningBrown = Color(0xFF8A5A14);
  static const Color online = Color(0xFF087B61);
  static const Color onlineLight = Color(0xFF55E2BA);

  // ── Avatar Palette ────────────────────────────────────────
  static const List<Color> avatarColors = [
    Color(0xFF5034C5),
    Color(0xFF087B61),
    Color(0xFFBA2351),
    Color(0xFFA55B06),
    Color(0xFF4A6B7C),
    Color(0xFF7A5C7A),
    border,
    Color(0xFF08624E),
    Color(0xFFFF98A9),
    Color(0xFF5A5E8A),
  ];

  // ── Misc UI Colors ────────────────────────────────────────
  static const Color orange = Color(0xFFB85C2A);
  static const Color orangeLight = Color(0xFFD27A45);
  static const Color sky = Color(0xFF4A7C99);
  static const Color emerald = Color(0xFF087B61);
  static const Color tealGreen = Color(0xFF4F8A7D);
  static const Color cyan = Color(0xFF5B8FA0);
  static const Color pink = Color(0xFFB5707F);
  static const Color slateIndigo = Color(0xFF5A5E8A);
  static const Color indigoDeep = Color(0xFF3A3F75);
  static const Color purple = Color(0xFF7A5C8A);

  // ── Disabled / Inactive ───────────────────────────────────
  static const Color disabled = Color(0xFFDAD7F4);
  static const Color disabledText = Color(0xFF686287);

  // ── Shadow helpers ────────────────────────────────────────
  static const Color shadow = Color(0xFF000000);

  // ── Podium / Dark screen ──────────────────────
  static const Color podiumBg = Color(0xFF141330);
  static const Color podiumBgMid = Color(0xFF171538);
  static const Color podiumBgAlt = Color(0xFF453080);

  // ── Quiz Arena ─────────────────────────────────────────────
  static const Color quizInk = Color(0xFF171538);
  static const Color quizInkMid = Color(0xFF29245C);
  static const Color quizGold = Color(0xFFFFD452);
  static const Color quizGoldDeep = Color(0xFFA55B06);
  static const Color quizBlue = Color(0xFF5034C5);
  static const Color quizViolet = Color(0xFF5A5E8A);
  static const Color quizBg = Color(0xFFF0EFFF);
  static const Color quizPanel = Color(0xFFFFFFFF);
  static const Color quizPanelAlt = Color(0xFFF1F0FF);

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
    colors: [Color(0xFFF8F7FF), Color(0xFFF0EFFF), Color(0xFFE8E6FA)],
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

    final condLabel = TextStyle(
      fontFamily: AppFonts.heading,
      fontSize: 17,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.3,
    );
    TextStyle typed({double? fontSize, Color? color, double? height}) =>
        TextStyle(
          fontFamily: AppFonts.typed,
          fontSize: fontSize,
          color: color,
          height: height,
        );

    const controlRadius = BorderRadius.all(Radius.circular(14));
    OutlineInputBorder inputBorder(Color c, [double w = 1.2]) =>
        OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: c, width: w),
        );

    return ThemeData(
      useMaterial3: true,
      fontFamily: AppFonts.body,
      scaffoldBackgroundColor: background,
      colorScheme:
          ColorScheme.fromSeed(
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
        foregroundColor: const Color(0xFFFFFFFF),
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.heading,
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: const Color(0xFFFFFFFF),
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 2,
        shadowColor: const Color(0x23211555),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          side: BorderSide(color: border, width: 1.2),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(22)),
          side: BorderSide(color: border, width: 1.5),
        ),
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.heading,
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: textPrimary,
        ),
        contentTextStyle: typed(
          fontSize: 13,
          color: textSecondary,
          height: 1.5,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: background,
        modalBackgroundColor: background,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: border,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          side: BorderSide(color: border, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: quizInk,
        contentTextStyle: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: const Color(0xFFFFFFFF),
        ),
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: controlRadius),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: const BoxDecoration(
          color: quizInk,
          borderRadius: controlRadius,
        ),
        textStyle: typed(fontSize: 12, color: const Color(0xFFFFFFFF)),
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
          shape: const RoundedRectangleBorder(borderRadius: controlRadius),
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
          shape: const RoundedRectangleBorder(borderRadius: controlRadius),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          side: const BorderSide(color: border, width: 1.2),
          foregroundColor: primary,
          textStyle: condLabel,
          shape: const RoundedRectangleBorder(borderRadius: controlRadius),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: primary,
          textStyle: condLabel.copyWith(fontSize: 16),
          shape: const RoundedRectangleBorder(borderRadius: controlRadius),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: successLight,
        side: const BorderSide(color: border, width: 1.2),
        labelStyle: condLabel.copyWith(fontSize: 15, color: textPrimary),
        shape: const RoundedRectangleBorder(borderRadius: controlRadius),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),
        labelStyle: typed(fontSize: 13, color: textSecondary),
        hintStyle: typed(fontSize: 13, color: textHint),
        errorStyle: typed(fontSize: 11.5, color: error),
        border: inputBorder(border),
        enabledBorder: inputBorder(border),
        focusedBorder: inputBorder(primary, 2),
        errorBorder: inputBorder(error),
        focusedErrorBorder: inputBorder(error, 2),
      ),
    );
  }
}
