// lib/theme/war_diary_theme.dart
//
// Fondasi desain "War Diary": dokumen militer krem di atas meja kayu.
// Butuh dependency: google_fonts (tambahkan di pubspec.yaml).
//
// Isi:
//   WD               → palet warna + gaya teks
//   WoodBackground   → meja kayu gelap + vignette
//   PaperPanel       → panel kertas lusuh dengan garis tepi ganda
//   SectionHeading   → judul bagian: ──── Teks ────
//   DottedDivider    → garis titik-titik
//   FolderTabBar     → tab bergaya map arsip
//   BrushButton      → tombol sapuan kuas (aksi utama)
//   PaperStripButton → tombol strip kertas (menu)
//   KeyHint          → petunjuk tombol (A Pilih, B Kembali)

import 'package:flutter/material.dart';
import 'app_fonts.dart';
import 'package:guessinchat/widgets/game_art.dart';

abstract class WD {
  // Warna
  static const paper = Color(0xFFE9E2D0);
  static const paperLight = Color(0xFFF3EEDF);
  static const paperDark = Color(0xFFD3C9AF);
  static const wood = Color(0xFF2B2118);
  static const woodLight = Color(0xFF4A3828);
  static const edge = Color(0xFF8A7358);
  static const ink = Color(0xFF26306B);
  static const text = Color(0xFF2A2622);
  static const textMuted = Color(0xFF6E6558);
  static const sage = Color(0xFFA9C79B);
  static const sageDark = Color(0xFF5E8A55);
  static const brick = Color(0xFFC98A7E);
  static const brickDark = Color(0xFF9E4B3E);

  // Judul & tombol: sans kondensed
  static TextStyle heading({
    double size = 18,
    Color color = text,
    FontWeight weight = FontWeight.w600,
  }) => TextStyle(
    fontFamily: AppFonts.heading,
    fontSize: size,
    color: color,
    fontWeight: weight,
    letterSpacing: 0.3,
  );

  // Teks formulir: mesin ketik
  static TextStyle typed({double size = 13, Color color = text}) => TextStyle(
    fontFamily: AppFonts.typed,
    fontSize: size,
    color: color,
    height: 1.45,
  );

  // Catatan tangan
  static TextStyle hand({double size = 20, Color color = ink}) => TextStyle(
    fontFamily: AppFonts.hand,
    fontSize: size,
    color: color,
    fontWeight: FontWeight.w600,
  );
}

// ─────────────────────────────────────────────────────────────
// LATAR
// ─────────────────────────────────────────────────────────────

class WoodBackground extends StatelessWidget {
  const WoodBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [WD.woodLight, WD.wood],
      ),
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          radius: 1.1,
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.45)],
          stops: const [0.55, 1],
        ),
      ),
      child: child,
    ),
  );
}

// ─────────────────────────────────────────────────────────────
// PANEL KERTAS
// ─────────────────────────────────────────────────────────────

class PaperPanel extends StatelessWidget {
  const PaperPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = WD.paper,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: color,
      // Tekstur kertas dari aset; hanya untuk panel kertas standar.
      image: color == WD.paper
          ? const DecorationImage(
              image: AssetImage(GameAssets.cardLight),
              fit: BoxFit.cover,
              opacity: 0.55,
            )
          : null,
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: WD.edge, width: 1.5),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.45),
          blurRadius: 14,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    padding: const EdgeInsets.all(5),
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: WD.edge.withValues(alpha: 0.55)),
      ),
      child: Padding(padding: padding, child: child),
    ),
  );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(child: Divider(color: WD.edge, thickness: 1.2)),
      Flexible(
        flex: 4,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: WD.heading(size: 17),
          ),
        ),
      ),
      const Expanded(child: Divider(color: WD.edge, thickness: 1.2)),
    ],
  );
}

class DottedDivider extends StatelessWidget {
  const DottedDivider({super.key, this.color = WD.edge});
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 6,
    width: double.infinity,
    child: CustomPaint(painter: _DotsPainter(color)),
  );
}

class _DotsPainter extends CustomPainter {
  _DotsPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    for (double x = 1; x < size.width; x += 5) {
      canvas.drawCircle(Offset(x, size.height / 2), 0.9, p);
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => old.color != color;
}

// ─────────────────────────────────────────────────────────────
// TAB MAP ARSIP
// ─────────────────────────────────────────────────────────────

class FolderTabBar extends StatelessWidget {
  const FolderTabBar({
    super.key,
    required this.labels,
    required this.icons,
    required this.selectedIndex,
    required this.onSelected,
  });
  final List<String> labels;
  final List<IconData> icons;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = MediaQuery.textScalerOf(
        context,
      ).scale(76).clamp(76.0, double.infinity);
      final tabs = Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: _FolderTab(
                label: labels[i],
                icon: icons[i],
                selected: i == selectedIndex,
                onTap: () => onSelected(i),
              ),
            ),
        ],
      );
      if (labels.length > 3 && box.maxWidth < labels.length * width) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(width: labels.length * width, child: tabs),
        );
      }
      return tabs;
    },
  );
}

class _FolderTab extends StatelessWidget {
  const _FolderTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.vertical(top: Radius.circular(10));
    final height = (MediaQuery.textScalerOf(context).scale(14) * 1.4 + 32)
        .clamp(52.0, double.infinity);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Material(
          color: selected ? WD.paper : WD.paperDark.withValues(alpha: 0.85),
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: WD.edge, width: selected ? 1.5 : 1),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              height: height + (selected ? 6 : 0),
              padding: const EdgeInsets.symmetric(vertical: 6),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(icon, size: 20, color: selected ? WD.ink : WD.textMuted),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: WD
                        .heading(
                          size: 14,
                          color: selected ? WD.ink : WD.textMuted,
                        )
                        .copyWith(height: 1.2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// TOMBOL
// ─────────────────────────────────────────────────────────────

/// Aksi utama: sapuan kuas hijau (default) atau merah bata.
class BrushButton extends StatelessWidget {
  const BrushButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = WD.sage,
    this.icon,
  });
  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final IconData? icon;

  /// Emoji di awal label diganti aset; "Coba lagi" memakai spanduk teks.
  List<Widget> _labelParts() {
    final plain = label.trim();
    if (plain.toLowerCase() == 'coba lagi') {
      return const [
        Flexible(child: TextBanner(TextBanners.cobaLagi, width: 120, label: 'Coba lagi')),
      ];
    }
    if (plain.startsWith('🚀')) {
      return [
        const UiIcon(UiIcons.play, size: 24),
        const SizedBox(width: 8),
        Flexible(
          child: Text(plain.substring('🚀'.length).trim(), textAlign: TextAlign.center),
        ),
      ];
    }
    for (final e in EmojiAssets.map.keys) {
      if (plain.startsWith(e)) {
        return [
          EmojiArt(e, size: 22),
          const SizedBox(width: 8),
          Flexible(
            child: Text(plain.substring(e.length).trim(), textAlign: TextAlign.center),
          ),
        ];
      }
    }
    return [Flexible(child: Text(label, textAlign: TextAlign.center))];
  }

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onPressed == null ? 0.5 : 1,
    child: CustomPaint(
      painter: _BrushPainter(color),
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: WD.text,
          minimumSize: const Size(160, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          textStyle: WD.hand(size: 22),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              AppIcon(icon, size: 20),
              const SizedBox(width: 8),
            ],
            ..._labelParts(),
          ],
        ),
      ),
    ),
  );
}

class _BrushPainter extends CustomPainter {
  _BrushPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final path = Path()
      ..moveTo(6, h * 0.18)
      ..quadraticBezierTo(w * 0.25, 0, w * 0.5, h * 0.08)
      ..quadraticBezierTo(w * 0.8, 0, w - 4, h * 0.15)
      ..quadraticBezierTo(w + 2, h * 0.5, w - 8, h * 0.85)
      ..quadraticBezierTo(w * 0.7, h * 1.02, w * 0.45, h * 0.94)
      ..quadraticBezierTo(w * 0.2, h, 4, h * 0.88)
      ..quadraticBezierTo(-3, h * 0.5, 6, h * 0.18)
      ..close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.92));
  }

  @override
  bool shouldRepaint(_BrushPainter old) => old.color != color;
}

/// Tombol menu berbentuk strip kertas; item terpilih diberi panah + tint hijau.
class PaperStripButton extends StatelessWidget {
  const PaperStripButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.selected = false,
  });
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool selected;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: selected
                ? const AppIcon(
                    Icons.play_arrow_rounded,
                    color: WD.paperLight,
                    size: 24,
                  )
                : null,
          ),
          Expanded(
            child: Material(
              color: selected ? const Color(0xFFDCE6C8) : WD.paperLight,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(3),
                side: BorderSide(
                  color: selected ? WD.sageDark : WD.edge,
                  width: selected ? 2 : 1.2,
                ),
              ),
              child: InkWell(
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        if (icon != null) ...[
                          AppIcon(icon, size: 20, color: WD.ink),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Text(
                            label,
                            overflow: TextOverflow.ellipsis,
                            style: WD.heading(size: 18),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Petunjuk tombol di pojok, mis. (A) Pilih.
class KeyHint extends StatelessWidget {
  const KeyHint(
    this.keyLabel,
    this.label, {
    super.key,
    this.color = WD.sageDark,
  });
  final String keyLabel, label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 26,
        height: 26,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 2),
        ),
        child: Text(keyLabel, style: WD.heading(size: 14, color: color)),
      ),
      const SizedBox(width: 8),
      Text(label, style: WD.heading(size: 15, color: WD.paperLight)),
    ],
  );
}
