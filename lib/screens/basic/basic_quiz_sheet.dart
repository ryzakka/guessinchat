// lib/screens/basic/basic_quiz_sheet.dart
//
// Widget sheet kuis untuk ruang BIASA (non-turnamen).
// Digunakan oleh BasicHostControlsMixin di basic_host_controls.dart.
//
// Pembaruan: Mendukung Layout Windows/Desktop (2 Kolom) dan Mobile (1 Kolom).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../shared/quiz_constants.dart';
import 'package:guessinchat/app_theme.dart';

const double _kDesktopBreakpoint = 850.0;

// ─────────────────────────────────────────────────────────────
// SHARED SHEET WIDGET (host & non-host)
// ─────────────────────────────────────────────────────────────

class QuizSheet extends StatelessWidget {
  final String title, subtitle;
  final String selectedCat, selectedDiff;
  final void Function(String key, String label) onCatChanged;
  final void Function(String key, String label, String labelKey) onDiffChanged;
  final String btnLabel;
  final Color btnColor;
  final VoidCallback onConfirm;

  /// Jumlah soal yang akan di-generate. null = tidak tampilkan picker (non-host).
  final int? questionCount;
  final void Function(int)? onCountChanged;

  const QuizSheet({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selectedCat,
    required this.selectedDiff,
    required this.onCatChanged,
    required this.onDiffChanged,
    required this.btnLabel,
    required this.btnColor,
    required this.onConfirm,
    this.questionCount,
    this.onCountChanged,
  });

  @override
  Widget build(BuildContext context) {
    final darkColor = HSLColor.fromColor(btnColor)
        .withLightness(
      (HSLColor.fromColor(btnColor).lightness - 0.18).clamp(0.0, 1.0),
    )
        .toColor();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= _kDesktopBreakpoint &&
            constraints.maxHeight >= 500;

        // Komponen Kategori
        final categorySection = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SLabel('KATEGORI'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: kCategories.map((cat) {
                final sel = cat.$2 == selectedCat;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onCatChanged(cat.$2, cat.$1);
                  },
                  child: _SChip(
                    selected: sel,
                    label: cat.$1,
                    activeColor: btnColor,
                  ),
                );
              }).toList(),
            ),
          ],
        );

        // Komponen Kesulitan
        final difficultySection = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SLabel('KESULITAN'),
            const SizedBox(height: 12),
            Row(
              children: kDifficulties
                  .map(
                    (d) => Expanded(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onDiffChanged(d.$2, d.$1, d.$3);
                    },
                    child: _SDiffCard(
                      selected: d.$3 == selectedDiff,
                      label: d.$1,
                      activeColor: btnColor,
                      margin: kDifficulties.last == d
                          ? EdgeInsets.zero
                          : const EdgeInsets.only(right: 8),
                    ),
                  ),
                ),
              )
                  .toList(),
            ),
          ],
        );

        // Komponen Jumlah Soal
        final countSection = (questionCount != null && onCountChanged != null)
            ? Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SLabel('JUMLAH SOAL'),
            const SizedBox(height: 12),
            _SCountPicker(
              count: questionCount!,
              onChanged: (val) {
                HapticFeedback.selectionClick();
                onCountChanged!(val);
              },
              activeColor: btnColor,
            ),
          ],
        )
            : const SizedBox.shrink();

        // Tombol Konfirmasi
        final confirmButton = GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            onConfirm();
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [btnColor, darkColor],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: darkColor.withValues(alpha: 0.50),
                  blurRadius: 0,
                  offset: const Offset(0, 4),
                ),
                BoxShadow(
                  color: btnColor.withValues(alpha: 0.22),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Center(
              child: Text(
                btnLabel,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        );

        // ── LAYOUT DESKTOP / WINDOWS ──
        if (isDesktop) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Container(
                margin: const EdgeInsets.only(
                  top: 40,
                ), // Margin atas jika dimunculkan sebagai modal
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Desktop Header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(32, 32, 24, 20),
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [btnColor, darkColor],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: darkColor.withValues(alpha: 0.45),
                                  blurRadius: 0,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                title.split(' ').first,
                                style: const TextStyle(fontSize: 26),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title.split(' ').skip(1).join(' '),
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: AppTheme.textPrimary,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                Text(
                                  subtitle,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.textHint,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 28,
                              color: AppTheme.textHint,
                            ),
                            hoverColor: AppTheme.surfaceSubtle,
                            splashRadius: 24,
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: AppTheme.border),

                    // Desktop Content (2 Kolom)
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(32),
                        physics: const BouncingScrollPhysics(),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Kolom Kiri: Kategori
                            Expanded(flex: 5, child: categorySection),
                            const SizedBox(width: 48),
                            // Kolom Kanan: Kesulitan, Soal, Tombol
                            Expanded(
                              flex: 4,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  difficultySection,
                                  if (questionCount != null) ...[
                                    const SizedBox(height: 28),
                                    countSection,
                                  ],
                                  const SizedBox(height: 40),
                                  confirmButton,
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // ── LAYOUT MOBILE / PONSEL ──
        return Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom),
            child: Container(
              constraints: BoxConstraints(
                maxHeight: constraints.maxHeight.isFinite
                    ? constraints.maxHeight * 0.96
                    : MediaQuery.sizeOf(context).height * 0.88,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Mobile Handle
                  Container(
                    width: 40,
                    height: 4.5,
                    margin: const EdgeInsets.only(top: 12, bottom: 4),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [btnColor, darkColor]),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  // Mobile Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [btnColor, darkColor],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: darkColor.withValues(alpha: 0.45),
                                blurRadius: 0,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              title.split(' ').first,
                              style: const TextStyle(fontSize: 22),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title.split(' ').skip(1).join(' '),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  color: AppTheme.textPrimary,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              Text(
                                subtitle,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textHint,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Mobile Content (1 Kolom)
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          categorySection,
                          const SizedBox(height: 24),
                          difficultySection,
                          if (questionCount != null) ...[
                            const SizedBox(height: 24),
                            countSection,
                          ],
                        ],
                      ),
                    ),
                  ),
                  // Tombol aksi utama selalu terlihat (sticky)
                  Container(
                    padding: EdgeInsets.fromLTRB(
                        20, 12, 20, 16 + MediaQuery.paddingOf(context).bottom),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: AppTheme.border)),
                    ),
                    child: confirmButton,
                  ),
                ],
              ),
            ));
      },
    );
  }
}

// ── Sheet local helpers ───────────────────────────────────────

class _SLabel extends StatelessWidget {
  final String text;
  const _SLabel(this.text);
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 4,
        height: 14,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.primaryLight, AppTheme.primaryDark],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 8),
      Text(
        text,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.2,
          color: AppTheme.textHint,
        ),
      ),
    ],
  );
}

class _SChip extends StatelessWidget {
  final bool selected;
  final String label;
  final Color activeColor;
  const _SChip({
    required this.selected,
    required this.label,
    required this.activeColor,
  });
  @override
  Widget build(BuildContext context) {
    final dark = HSLColor.fromColor(activeColor)
        .withLightness(
      (HSLColor.fromColor(activeColor).lightness - 0.18).clamp(0.0, 1.0),
    )
        .toColor();
    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        gradient: selected
            ? LinearGradient(
          colors: [activeColor, dark],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        )
            : null,
        color: selected ? null : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected
              ? dark.withValues(alpha: 0.55)
              : const Color(0xFFE2E8F0),
          width: 1.5,
        ),
        boxShadow: selected
            ? [
          BoxShadow(
            color: dark.withValues(alpha: 0.42),
            blurRadius: 0,
            offset: const Offset(0, 3),
          ),
        ]
            : [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 0,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: selected ? Colors.white : AppTheme.textSecondary,
        ),
      ),
    );
  }
}

class _SDiffCard extends StatelessWidget {
  final bool selected;
  final String label;
  final Color activeColor;
  final EdgeInsets margin;
  const _SDiffCard({
    required this.selected,
    required this.label,
    required this.activeColor,
    required this.margin,
  });
  @override
  Widget build(BuildContext context) {
    final parts = label.split(' ');
    final emoji = parts.first;
    final text = parts.skip(1).join(' ');
    final dark = HSLColor.fromColor(activeColor)
        .withLightness(
      (HSLColor.fromColor(activeColor).lightness - 0.18).clamp(0.0, 1.0),
    )
        .toColor();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      margin: margin,
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        gradient: selected
            ? LinearGradient(
          colors: [activeColor, dark],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        )
            : null,
        color: selected ? null : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected
              ? dark.withValues(alpha: 0.55)
              : const Color(0xFFE2E8F0),
          width: 1.5,
        ),
        boxShadow: selected
            ? [
          BoxShadow(
            color: dark.withValues(alpha: 0.42),
            blurRadius: 0,
            offset: const Offset(0, 3),
          ),
        ]
            : [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 0,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(height: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : AppTheme.textHint,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Number Picker jumlah soal ─────────────────────────────────

class _SCountPicker extends StatelessWidget {
  final int count;
  final void Function(int) onChanged;
  final Color activeColor;

  const _SCountPicker({
    required this.count,
    required this.onChanged,
    required this.activeColor,
  });

  static const _presets = [1, 3, 5, 10, 15, 20];

  @override
  Widget build(BuildContext context) {
    final dark = HSLColor.fromColor(activeColor)
        .withLightness(
      (HSLColor.fromColor(activeColor).lightness - 0.18).clamp(0.0, 1.0),
    )
        .toColor();

    // Hitung info batch untuk preview
    final batches = <int>[];
    int rem = count;
    while (rem > 0) {
      final b = rem.clamp(1, 5);
      batches.add(b);
      rem -= b;
    }
    final batchInfo = batches.length == 1
        ? '1 request ke AI'
        : '${batches.length} request (${batches.join('-')})';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Preset chips
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _presets.map((n) {
            final sel = n == count;
            return GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                onChanged(n);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                width: 52,
                height: 42,
                decoration: BoxDecoration(
                  gradient: sel
                      ? LinearGradient(
                    colors: [activeColor, dark],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  )
                      : null,
                  color: sel ? null : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: sel
                        ? dark.withValues(alpha: 0.55)
                        : const Color(0xFFE2E8F0),
                    width: 1.5,
                  ),
                  boxShadow: sel
                      ? [
                    BoxShadow(
                      color: dark.withValues(alpha: 0.42),
                      blurRadius: 0,
                      offset: const Offset(0, 3),
                    ),
                  ]
                      : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 0,
                      offset: const Offset(0, 1.5),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    '$n',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: sel ? Colors.white : AppTheme.textSecondary,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 16),

        // Stepper manual ±1
        Row(
          children: [
            // Tombol −
            GestureDetector(
              onTap: count > 1
                  ? () {
                HapticFeedback.selectionClick();
                onChanged(count - 1);
              }
                  : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: count > 1
                      ? activeColor.withValues(alpha: 0.10)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: count > 1
                        ? activeColor.withValues(alpha: 0.30)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Center(
                  child: Text(
                    '−',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: count > 1 ? activeColor : AppTheme.textHint,
                    ),
                  ),
                ),
              ),
            ),

            // Counter display
            Expanded(
              child: Column(
                children: [
                  Text(
                    '$count soal',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: activeColor,
                      letterSpacing: -0.5,
                    ),
                  ),
                  Text(
                    batchInfo,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textHint,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            // Tombol +
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                onChanged(count + 1);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: activeColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: activeColor.withValues(alpha: 0.30),
                  ),
                ),
                child: Center(
                  child: Text(
                    '+',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: activeColor,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}