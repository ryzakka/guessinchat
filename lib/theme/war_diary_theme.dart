import 'arcade.dart';
import 'package:flutter/material.dart';
import 'app_fonts.dart';
import 'package:guessinchat/widgets/game_art.dart';

abstract class WD {
  // Warna
  static const paper = Color(0xFFF5F4FF);
  static const paperLight = Color(0xFFFFFFFF);
  static const paperDark = Color(0xFFDAD7F4);
  static const wood = Color(0xFF171538);
  static const woodLight = Color(0xFF29245C);
  static const edge = Color(0xFFCCC8EA);
  static const ink = Color(0xFF5034C5);
  static const text = Color(0xFF211F48);
  static const textMuted = Color(0xFF656283);
  static const sage = Color(0xFF78EBC7);
  static const sageDark = Color(0xFF087B61);
  static const brick = Color(0xFFFF98A9);
  static const brickDark = Color(0xFFBA2351);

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

  // Body copy
  static TextStyle typed({double size = 13, Color color = text}) => TextStyle(
    fontFamily: AppFonts.typed,
    fontWeight: FontWeight.w600,
    fontSize: size,
    color: color,
    height: 1.45,
  );

  // Emphasis
  static TextStyle hand({double size = 20, Color color = ink}) => TextStyle(
    fontFamily: AppFonts.hand,
    fontSize: size,
    color: color,
    fontWeight: FontWeight.w800,
  );
}

// ─────────────────────────────────────────────────────────────
// LATAR
// ─────────────────────────────────────────────────────────────

class WoodBackground extends StatelessWidget {
  const WoodBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Sky(child: child);
}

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
    decoration: Arcade.panel(color: color),
    padding: padding,
    child: child,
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
          child: EmojiText(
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
    const radius = BorderRadius.all(Radius.circular(14));
    final height = (MediaQuery.textScalerOf(context).scale(14) * 1.4 + 32)
        .clamp(52.0, double.infinity);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Material(
          color: selected ? Arcade.gold : WD.paperLight,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: WD.edge, width: selected ? 1.5 : 1),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              height: height + 6,
              padding: const EdgeInsets.symmetric(vertical: 6),
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(
                    icon,
                    size: 20,
                    color: selected ? WD.ink : WD.textMuted,
                  ),
                  EmojiText(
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

  @override
  Widget build(BuildContext context) {
    final danger = color == WD.brick;
    final foreground = danger ? WD.brickDark : Arcade.ink;
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: danger
            ? const Color(0xffffe1e7)
            : color == WD.sage
            ? Arcade.gold
            : color,
        foregroundColor: foreground,
        minimumSize: const Size(128, 50),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        textStyle: Arcade.title(16, foreground),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 21, color: foreground),
            const SizedBox(width: 8),
          ],
          Flexible(child: EmojiText(label, textAlign: TextAlign.center)),
        ],
      ),
    );
  }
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
              color: selected ? const Color(0xFFCEF8EB) : WD.paperLight,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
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
                          child: EmojiText(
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
      EmojiText(label, style: WD.heading(size: 15, color: WD.paperLight)),
    ],
  );
}
