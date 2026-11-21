// ═══════════════════════════════════════════════════════════════
// QUIZ SETUP SHEET  &  TOURNAMENT SETUP SHEET
// Drop-in replacement untuk showQuizSettingsDialog (chat_screen.dart)
// dan showTournamentSetupDialog (tournament_controller.dart)
//
// Cara pakai:
//   QuizSetupSheet.show(context, ...)
//   TournamentSetupSheet.show(context, ...)
// ═══════════════════════════════════════════════════════════════

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guessinchat/app_theme.dart';
import 'quiz_constants.dart';

// ─────────────────────────────────────────────────────────────
// SHARED CONSTANTS
// ─────────────────────────────────────────────────────────────

const _kDiffColors = [
  Color(0xFF16A34A), // mudah — hijau
  Color(0xFFD97706), // sedang — amber
  Color(0xFFE11D48), // sulit — merah
];
const _kDiffDark = [
  Color(0xFF15803D),
  Color(0xFFB45309),
  Color(0xFFBE123C),
];
const _kDiffBg = [
  Color(0xFFF0FDF4),
  Color(0xFFFFF7ED),
  Color(0xFFFFF1F2),
];

// ═══════════════════════════════════════════════════════════════
// QUIZ SETUP SHEET
// ═══════════════════════════════════════════════════════════════

class QuizSetupSheet extends StatefulWidget {
  final String initialCategory;
  final String initialCategoryLabel;
  final String initialDifficulty;
  final String initialDifficultyLabel;
  final String initialDifficultyKey;
  final void Function({
  required String category,
  required String categoryLabel,
  required String difficulty,
  required String difficultyLabel,
  required String difficultyKey,
  }) onConfirm;

  const QuizSetupSheet._({
    required this.initialCategory,
    required this.initialCategoryLabel,
    required this.initialDifficulty,
    required this.initialDifficultyLabel,
    required this.initialDifficultyKey,
    required this.onConfirm,
  });

  static Future<void> show(
      BuildContext context, {
        required String initialCategory,
        required String initialCategoryLabel,
        required String initialDifficulty,
        required String initialDifficultyLabel,
        required String initialDifficultyKey,
        required void Function({
        required String category,
        required String categoryLabel,
        required String difficulty,
        required String difficultyLabel,
        required String difficultyKey,
        }) onConfirm,
      }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (_) => QuizSetupSheet._(
        initialCategory: initialCategory,
        initialCategoryLabel: initialCategoryLabel,
        initialDifficulty: initialDifficulty,
        initialDifficultyLabel: initialDifficultyLabel,
        initialDifficultyKey: initialDifficultyKey,
        onConfirm: onConfirm,
      ),
    );
  }

  @override
  State<QuizSetupSheet> createState() => _QuizSetupSheetState();
}

class _QuizSetupSheetState extends State<QuizSetupSheet>
    with SingleTickerProviderStateMixin {
  late String _category;
  late String _categoryLabel;
  late int _diffIdx;
  bool _useCustom = false;
  final _customCtrl = TextEditingController();
  late AnimationController _enterCtrl;
  late Animation<double> _enterAnim;

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
    _categoryLabel = widget.initialCategoryLabel;
    _diffIdx = kDifficulties.indexWhere((d) => d.$2 == widget.initialDifficulty);
    if (_diffIdx < 0) _diffIdx = 0;

    _enterCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 420));
    _enterAnim = CurvedAnimation(parent: _enterCtrl, curve: Curves.easeOutCubic);
    _enterCtrl.forward();
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    _enterCtrl.dispose();
    super.dispose();
  }

  void _selectCategory(String cat, String label) {
    setState(() {
      _category = cat;
      _categoryLabel = label;
      _useCustom = false;
      _customCtrl.clear();
    });
    HapticFeedback.selectionClick();
  }

  void _confirm() {
    final custom = _customCtrl.text.trim();
    widget.onConfirm(
      category: custom.isNotEmpty ? custom : _category,
      categoryLabel: custom.isNotEmpty ? '✏️ $custom' : _categoryLabel,
      difficulty: kDifficulties[_diffIdx].$2,
      difficultyLabel: kDifficulties[_diffIdx].$1,
      difficultyKey: kDifficulties[_diffIdx].$3,
    );
    Navigator.pop(context);
    HapticFeedback.mediumImpact();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final screenH = MediaQuery.of(context).size.height;
    final screenW = MediaQuery.of(context).size.width;
    final isWide = screenW >= 600;

    return AnimatedBuilder(
      animation: _enterAnim,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, 32 * (1 - _enterAnim.value)),
        child: Opacity(opacity: _enterAnim.value, child: child),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottom),
          child: Container(
            constraints: BoxConstraints(maxHeight: screenH * 0.90),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              // ── Handle ───────────────────────────────────────
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 4),
                child: Center(
                  child: Container(
                    width: 36, height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),

              // ── Header ───────────────────────────────────────
              _SheetHeader(
                emoji: '🎮',
                title: 'Buat Kuis Baru',
                subtitle: 'Pilih topik & tingkat kesulitan',
                gradient: const [AppTheme.primaryLight, AppTheme.primaryDark],
                glowColor: AppTheme.primary,
              ),

              // ── Body ─────────────────────────────────────────
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                      isWide ? 28 : 16, 8, isWide ? 28 : 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // KATEGORI section
                      _SectionHeader(label: 'KATEGORI', icon: '🗂️'),
                      const SizedBox(height: 10),

                      // Category chips — responsive wrap
                      Wrap(
                        spacing: 7, runSpacing: 7,
                        children: [
                          ...kCategories.map((cat) {
                            final sel = cat.$2 == _category && !_useCustom;
                            return _CategoryChip(
                              label: cat.$1,
                              selected: sel,
                              onTap: () => _selectCategory(cat.$2, cat.$1),
                            );
                          }),
                          _CategoryChip(
                            label: '✏️ Lainnya',
                            selected: _useCustom,
                            onTap: () {
                              setState(() => _useCustom = true);
                              HapticFeedback.selectionClick();
                            },
                          ),
                        ],
                      ),

                      // Custom input — animated
                      AnimatedSize(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        child: _useCustom
                            ? Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: _CustomInput(
                            controller: _customCtrl,
                            hint: 'Contoh: Anime, K-Pop, Coding, Mitologi...',
                            prefix: '✏️',
                            onClear: () => setState(() {
                              _useCustom = false;
                              _customCtrl.clear();
                            }),
                            onChanged: (_) => setState(() {}),
                          ),
                        )
                            : const SizedBox.shrink(),
                      ),

                      const SizedBox(height: 20),

                      // KESULITAN section
                      _SectionHeader(label: 'KESULITAN', icon: '⚡'),
                      const SizedBox(height: 10),

                      // Difficulty cards — 3 columns
                      Row(
                        children: List.generate(kDifficulties.length, (i) {
                          final diff = kDifficulties[i];
                          final sel = _diffIdx == i;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                  right: i < kDifficulties.length - 1 ? 8 : 0),
                              child: _DifficultyTile(
                                emoji: diff.$1.split(' ').first,
                                label: diff.$1.split(' ').last,
                                color: _kDiffColors[i],
                                darkColor: _kDiffDark[i],
                                bgColor: _kDiffBg[i],
                                selected: sel,
                                onTap: () {
                                  setState(() => _diffIdx = i);
                                  HapticFeedback.selectionClick();
                                },
                              ),
                            ),
                          );
                        }),
                      ),

                      const SizedBox(height: 24),

                      // Start button
                      _ActionButton(
                        label: '🎲  Mulai Kuis!',
                        gradient: const [AppTheme.primaryLight, AppTheme.primaryDark],
                        shadowColor: AppTheme.primaryDark,
                        enabled: !_useCustom || _customCtrl.text.trim().isNotEmpty,
                        onTap: _confirm,
                      ),
                    ],
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// TOURNAMENT SETUP SHEET
// ═══════════════════════════════════════════════════════════════

class TournamentSetupSheet extends StatefulWidget {
  final String initialCategory;
  final String initialCategoryLabel;
  final String initialDifficulty;
  final String initialDifficultyLabel;
  final String initialDifficultyKey;
  final void Function({
  required int total,
  required String category,
  required String categoryLabel,
  required String difficulty,
  required String difficultyLabel,
  required String difficultyKey,
  }) onConfirm;

  const TournamentSetupSheet._({
    required this.initialCategory,
    required this.initialCategoryLabel,
    required this.initialDifficulty,
    required this.initialDifficultyLabel,
    required this.initialDifficultyKey,
    required this.onConfirm,
  });

  static Future<void> show(
      BuildContext context, {
        required String initialCategory,
        required String initialCategoryLabel,
        required String initialDifficulty,
        required String initialDifficultyLabel,
        required String initialDifficultyKey,
        required void Function({
        required int total,
        required String category,
        required String categoryLabel,
        required String difficulty,
        required String difficultyLabel,
        required String difficultyKey,
        }) onConfirm,
      }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (_) => TournamentSetupSheet._(
        initialCategory: initialCategory,
        initialCategoryLabel: initialCategoryLabel,
        initialDifficulty: initialDifficulty,
        initialDifficultyLabel: initialDifficultyLabel,
        initialDifficultyKey: initialDifficultyKey,
        onConfirm: onConfirm,
      ),
    );
  }

  @override
  State<TournamentSetupSheet> createState() => _TournamentSetupSheetState();
}

class _TournamentSetupSheetState extends State<TournamentSetupSheet>
    with SingleTickerProviderStateMixin {
  int _total = 5;
  bool _useCustomTotal = false;
  late String _category;
  late String _categoryLabel;
  bool _useCustomCategory = false;
  late int _diffIdx;

  final _totalCtrl = TextEditingController();
  final _categoryCtrl = TextEditingController();
  late AnimationController _enterCtrl;
  late Animation<double> _enterAnim;

  static const _presetTotals = [3, 5, 7, 10];

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
    _categoryLabel = widget.initialCategoryLabel;
    _diffIdx = kDifficulties.indexWhere((d) => d.$2 == widget.initialDifficulty);
    if (_diffIdx < 0) _diffIdx = 0;

    _enterCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 420));
    _enterAnim =
        CurvedAnimation(parent: _enterCtrl, curve: Curves.easeOutCubic);
    _enterCtrl.forward();
  }

  @override
  void dispose() {
    _totalCtrl.dispose();
    _categoryCtrl.dispose();
    _enterCtrl.dispose();
    super.dispose();
  }

  bool get _canConfirm {
    if (_useCustomTotal && _totalCtrl.text.trim().isEmpty) return false;
    if (_useCustomCategory && _categoryCtrl.text.trim().isEmpty) return false;
    return true;
  }

  int get _effectiveTotal {
    if (_useCustomTotal) {
      return int.tryParse(_totalCtrl.text.trim()) ?? _total;
    }
    return _total;
  }

  void _confirm() {
    if (!_canConfirm) return;
    final catCustom = _categoryCtrl.text.trim();
    widget.onConfirm(
      total: _effectiveTotal,
      category: catCustom.isNotEmpty ? catCustom : _category,
      categoryLabel: catCustom.isNotEmpty ? '✏️ $catCustom' : _categoryLabel,
      difficulty: kDifficulties[_diffIdx].$2,
      difficultyLabel: kDifficulties[_diffIdx].$1,
      difficultyKey: kDifficulties[_diffIdx].$3,
    );
    Navigator.pop(context);
    HapticFeedback.heavyImpact();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final screenH = MediaQuery.of(context).size.height;
    final screenW = MediaQuery.of(context).size.width;
    final isWide = screenW >= 600;

    return AnimatedBuilder(
      animation: _enterAnim,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, 40 * (1 - _enterAnim.value)),
        child: Opacity(opacity: _enterAnim.value, child: child),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottom),
          child: Container(
            constraints: BoxConstraints(maxHeight: screenH * 0.92),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              // ── Handle ───────────────────────────────────────
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 4),
                child: Center(
                  child: Container(
                    width: 36, height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),

              // ── Header ───────────────────────────────────────
              _SheetHeader(
                emoji: '🏆',
                title: 'Mode Turnamen',
                subtitle: 'Rangkaian soal berurutan + podium',
                gradient: const [AppTheme.warningAmber, AppTheme.warning],
                glowColor: AppTheme.warningAmber,
              ),

              // ── Body ─────────────────────────────────────────
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                      isWide ? 28 : 16, 8, isWide ? 28 : 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── JUMLAH SOAL ──────────────────────────
                      _SectionHeader(label: 'JUMLAH SOAL', icon: '📝'),
                      const SizedBox(height: 10),

                      _TotalPicker(
                        presets: _presetTotals,
                        selected: _total,
                        useCustom: _useCustomTotal,
                        customCtrl: _totalCtrl,
                        onSelect: (n) => setState(() {
                          _total = n;
                          _useCustomTotal = false;
                          _totalCtrl.clear();
                          HapticFeedback.selectionClick();
                        }),
                        onCustomTap: () {
                          setState(() => _useCustomTotal = true);
                          HapticFeedback.selectionClick();
                        },
                        onCustomChanged: (_) => setState(() {}),
                      ),

                      const SizedBox(height: 20),

                      // ── KATEGORI ─────────────────────────────
                      _SectionHeader(label: 'KATEGORI', icon: '🗂️'),
                      const SizedBox(height: 10),

                      Wrap(
                        spacing: 7, runSpacing: 7,
                        children: [
                          ...kCategories.map((cat) {
                            final sel =
                                cat.$2 == _category && !_useCustomCategory;
                            return _CategoryChip(
                              label: cat.$1,
                              selected: sel,
                              onTap: () => setState(() {
                                _category = cat.$2;
                                _categoryLabel = cat.$1;
                                _useCustomCategory = false;
                                _categoryCtrl.clear();
                                HapticFeedback.selectionClick();
                              }),
                            );
                          }),
                          _CategoryChip(
                            label: '✏️ Lainnya',
                            selected: _useCustomCategory,
                            onTap: () {
                              setState(() => _useCustomCategory = true);
                              HapticFeedback.selectionClick();
                            },
                          ),
                        ],
                      ),

                      AnimatedSize(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        child: _useCustomCategory
                            ? Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: _CustomInput(
                            controller: _categoryCtrl,
                            hint:
                            'Contoh: Mitologi Yunani, K-Pop, Anime...',
                            prefix: '🎯',
                            autofocus: true,
                            onClear: () => setState(() {
                              _useCustomCategory = false;
                              _categoryCtrl.clear();
                            }),
                            onChanged: (_) => setState(() {}),
                          ),
                        )
                            : const SizedBox.shrink(),
                      ),

                      const SizedBox(height: 20),

                      // ── KESULITAN ─────────────────────────────
                      _SectionHeader(label: 'KESULITAN', icon: '⚡'),
                      const SizedBox(height: 10),

                      Row(
                        children: List.generate(kDifficulties.length, (i) {
                          final diff = kDifficulties[i];
                          final sel = _diffIdx == i;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                  right: i < kDifficulties.length - 1 ? 8 : 0),
                              child: _DifficultyTile(
                                emoji: diff.$1.split(' ').first,
                                label: diff.$1.split(' ').last,
                                color: _kDiffColors[i],
                                darkColor: _kDiffDark[i],
                                bgColor: _kDiffBg[i],
                                selected: sel,
                                onTap: () {
                                  setState(() => _diffIdx = i);
                                  HapticFeedback.selectionClick();
                                },
                              ),
                            ),
                          );
                        }),
                      ),

                      const SizedBox(height: 24),

                      // ── Summary preview ───────────────────────
                      _TournamentSummary(
                        total: _effectiveTotal,
                        categoryLabel: _useCustomCategory
                            ? (_categoryCtrl.text.trim().isNotEmpty
                            ? _categoryCtrl.text.trim()
                            : '...')
                            : _categoryLabel,
                        diffLabel: kDifficulties[_diffIdx].$1,
                        diffColor: _kDiffColors[_diffIdx],
                      ),

                      const SizedBox(height: 16),

                      // ── Start button ──────────────────────────
                      _ActionButton(
                        label: '🚀  Mulai Turnamen!',
                        gradient: const [
                          AppTheme.warningAmber,
                          AppTheme.warning,
                        ],
                        shadowColor: AppTheme.warningBrown,
                        enabled: _canConfirm,
                        onTap: _confirm,
                      ),
                    ],
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// SHARED SUB-WIDGETS
// ═══════════════════════════════════════════════════════════════

// ── Sheet Header ─────────────────────────────────────────────
class _SheetHeader extends StatelessWidget {
  final String emoji, title, subtitle;
  final List<Color> gradient;
  final Color glowColor;
  const _SheetHeader({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.gradient,
    required this.glowColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      child: Row(children: [
        // Icon box
        Container(
          width: 52, height: 52,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: glowColor.withValues(alpha: 0.40),
                blurRadius: 0,
                offset: const Offset(0, 3),
              ),
              BoxShadow(
                color: glowColor.withValues(alpha: 0.20),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Stack(children: [
            Positioned(
              top: 0, left: 0, right: 0,
              child: Container(
                height: 20,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    Colors.white.withValues(alpha: 0.28),
                    Colors.white.withValues(alpha: 0.0),
                  ], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                  borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
                ),
              ),
            ),
            Center(child: Text(emoji, style: const TextStyle(fontSize: 24))),
          ]),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.textPrimary,
                    letterSpacing: -0.5)),
            const SizedBox(height: 2),
            Text(subtitle,
                style: const TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textHint,
                    fontWeight: FontWeight.w500)),
          ]),
        ),
      ]),
    );
  }
}

// ── Section Header ───────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final String label, icon;
  const _SectionHeader({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Text(icon, style: const TextStyle(fontSize: 13)),
      const SizedBox(width: 6),
      Text(label,
          style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.3,
              color: AppTheme.textSecondary)),
    ]);
  }
}

// ── Category Chip ────────────────────────────────────────────
class _CategoryChip extends StatefulWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_CategoryChip> createState() => _CategoryChipState();
}

class _CategoryChipState extends State<_CategoryChip>
    with SingleTickerProviderStateMixin {
  late AnimationController _scaleCtrl;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _scaleCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 100));
    _scaleAnim = Tween(begin: 1.0, end: 0.93)
        .animate(CurvedAnimation(parent: _scaleCtrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _scaleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        _scaleCtrl.forward();
      },
      onTapUp: (_) {
        _scaleCtrl.reverse();
      },
      onTapCancel: () {
        _scaleCtrl.reverse();
      },
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _scaleAnim,
        builder: (_, child) =>
            Transform.scale(scale: _scaleAnim.value, child: child),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            gradient: widget.selected
                ? const LinearGradient(
              colors: [AppTheme.primaryLight, AppTheme.primaryDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            )
                : null,
            color: widget.selected ? null : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: widget.selected
                  ? AppTheme.primaryDark.withValues(alpha: 0.60)
                  : AppTheme.border,
              width: widget.selected ? 1.5 : 1.2,
            ),
            boxShadow: widget.selected
                ? [
              BoxShadow(
                color: AppTheme.primaryDark.withValues(alpha: 0.35),
                blurRadius: 0,
                offset: const Offset(0, 2.5),
              ),
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: 0.18),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ]
                : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 0,
                offset: const Offset(0, 1.5),
              ),
            ],
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: widget.selected ? Colors.white : AppTheme.textSecondary,
              letterSpacing: -0.1,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Difficulty Tile ──────────────────────────────────────────
class _DifficultyTile extends StatefulWidget {
  final String emoji, label;
  final Color color, darkColor, bgColor;
  final bool selected;
  final VoidCallback onTap;

  const _DifficultyTile({
    required this.emoji,
    required this.label,
    required this.color,
    required this.darkColor,
    required this.bgColor,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_DifficultyTile> createState() => _DifficultyTileState();
}

class _DifficultyTileState extends State<_DifficultyTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 100));
    _scale = Tween(begin: 1.0, end: 0.92)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) => _ctrl.reverse(),
      onTapCancel: () => _ctrl.reverse(),
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _scale,
        builder: (_, child) =>
            Transform.scale(scale: _scale.value, child: child),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            gradient: widget.selected
                ? LinearGradient(
              colors: [widget.color, widget.darkColor],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            )
                : null,
            color: widget.selected ? null : widget.bgColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.selected
                  ? widget.darkColor.withValues(alpha: 0.60)
                  : widget.color.withValues(alpha: 0.22),
              width: widget.selected ? 1.5 : 1.2,
            ),
            boxShadow: widget.selected
                ? [
              BoxShadow(
                color: widget.darkColor.withValues(alpha: 0.42),
                blurRadius: 0,
                offset: const Offset(0, 3),
              ),
              BoxShadow(
                color: widget.color.withValues(alpha: 0.22),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ]
                : [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.10),
                blurRadius: 0,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(children: [
            Text(widget.emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 4),
            Text(
              widget.label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: widget.selected
                    ? Colors.white
                    : widget.darkColor,
              ),
            ),
            if (widget.selected) ...[
              const SizedBox(height: 3),
              Container(
                width: 16, height: 2,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.60),
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}

// ── Total Picker (turnamen) ──────────────────────────────────
class _TotalPicker extends StatelessWidget {
  final List<int> presets;
  final int selected;
  final bool useCustom;
  final TextEditingController customCtrl;
  final void Function(int) onSelect;
  final VoidCallback onCustomTap;
  final void Function(String) onCustomChanged;

  const _TotalPicker({
    required this.presets,
    required this.selected,
    required this.useCustom,
    required this.customCtrl,
    required this.onSelect,
    required this.onCustomTap,
    required this.onCustomChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(
        children: [
          ...presets.map((n) {
            final sel = !useCustom && n == selected;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _NumberPresetTile(
                  number: n,
                  selected: sel,
                  onTap: () => onSelect(n),
                ),
              ),
            );
          }),
          // Custom tile
          Expanded(
            child: _NumberPresetTile(
              number: null,
              selected: useCustom,
              onTap: onCustomTap,
            ),
          ),
        ],
      ),
      AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: useCustom
            ? Padding(
          padding: const EdgeInsets.only(top: 12),
          child: _CustomInput(
            controller: customCtrl,
            hint: 'Masukkan jumlah soal (maks 20)',
            prefix: '🔢',
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              _MaxValueFormatter(20),
            ],
            onChanged: onCustomChanged,
          ),
        )
            : const SizedBox.shrink(),
      ),
    ]);
  }
}

class _NumberPresetTile extends StatefulWidget {
  final int? number; // null = custom
  final bool selected;
  final VoidCallback onTap;

  const _NumberPresetTile({
    required this.number,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_NumberPresetTile> createState() => _NumberPresetTileState();
}

class _NumberPresetTileState extends State<_NumberPresetTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 80));
    _scale = Tween(begin: 1.0, end: 0.90)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCustom = widget.number == null;
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) => _ctrl.reverse(),
      onTapCancel: () => _ctrl.reverse(),
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _scale,
        builder: (_, child) =>
            Transform.scale(scale: _scale.value, child: child),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            gradient: widget.selected
                ? const LinearGradient(
              colors: [AppTheme.warningAmber, AppTheme.warning],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            )
                : null,
            color: widget.selected ? null : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: widget.selected
                  ? AppTheme.warningBrown.withValues(alpha: 0.55)
                  : AppTheme.border,
              width: widget.selected ? 1.5 : 1.2,
            ),
            boxShadow: widget.selected
                ? [
              BoxShadow(
                color: AppTheme.warningBrown.withValues(alpha: 0.42),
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
          child: Center(
            child: isCustom
                ? Column(mainAxisSize: MainAxisSize.min, children: [
              Text('✏️',
                  style: TextStyle(
                      fontSize: 15,
                      color: widget.selected ? Colors.white : null)),
              const SizedBox(height: 2),
              Text('Lain',
                  style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: widget.selected
                          ? Colors.white
                          : AppTheme.textHint)),
            ])
                : Text(
              '${widget.number}',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: widget.selected
                    ? Colors.white
                    : AppTheme.textSecondary,
                letterSpacing: -0.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Custom Text Input ────────────────────────────────────────
class _CustomInput extends StatelessWidget {
  final TextEditingController controller;
  final String hint, prefix;
  final bool autofocus;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final VoidCallback? onClear;
  final void Function(String)? onChanged;

  const _CustomInput({
    required this.controller,
    required this.hint,
    required this.prefix,
    this.autofocus = false,
    this.keyboardType,
    this.inputFormatters,
    this.onClear,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppTheme.primary.withValues(alpha: 0.30),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryDark.withValues(alpha: 0.10),
            blurRadius: 0,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(children: [
        Padding(
          padding: const EdgeInsets.only(left: 12),
          child:
          Text(prefix, style: const TextStyle(fontSize: 16)),
        ),
        Expanded(
          child: TextField(
            controller: controller,
            autofocus: autofocus,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            textCapitalization: keyboardType == TextInputType.number
                ? TextCapitalization.none
                : TextCapitalization.sentences,
            maxLength: keyboardType == TextInputType.number ? 2 : 50,
            style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle:
              const TextStyle(fontSize: 12, color: AppTheme.textHint),
              counterText: '',
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            ),
            onChanged: onChanged,
          ),
        ),
        if (onClear != null)
          GestureDetector(
            onTap: onClear,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Container(
                width: 20, height: 20,
                decoration: BoxDecoration(
                  color: AppTheme.textMuted,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close_rounded,
                    size: 12, color: Colors.white),
              ),
            ),
          ),
      ]),
    );
  }
}

// ── Tournament Summary preview ───────────────────────────────
class _TournamentSummary extends StatelessWidget {
  final int total;
  final String categoryLabel, diffLabel;
  final Color diffColor;

  const _TournamentSummary({
    required this.total,
    required this.categoryLabel,
    required this.diffLabel,
    required this.diffColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          AppTheme.warningAmber.withValues(alpha: 0.07),
          AppTheme.warning.withValues(alpha: 0.03),
        ]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.warningAmber.withValues(alpha: 0.22),
          width: 1.5,
        ),
      ),
      child: Row(children: [
        const Text('📋', style: TextStyle(fontSize: 18)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('RINGKASAN TURNAMEN',
                style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                    color: AppTheme.textHint)),
            const SizedBox(height: 4),
            Text(
              '$total soal  •  $categoryLabel',
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary),
              overflow: TextOverflow.ellipsis,
            ),
          ]),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: diffColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: diffColor.withValues(alpha: 0.30), width: 1.2),
          ),
          child: Text(
            diffLabel.split(' ').last,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: diffColor),
          ),
        ),
      ]),
    );
  }
}

// ── Action Button ────────────────────────────────────────────
class _ActionButton extends StatefulWidget {
  final String label;
  final List<Color> gradient;
  final Color shadowColor;
  final bool enabled;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.gradient,
    required this.shadowColor,
    required this.enabled,
    required this.onTap,
  });

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: widget.enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: widget.enabled ? () => setState(() => _pressed = false) : null,
      onTap: widget.enabled ? widget.onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(0, _pressed ? 3.0 : 0, 0),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: widget.enabled
                ? widget.gradient
                : [AppTheme.disabled, AppTheme.disabled],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: (!widget.enabled || _pressed)
              ? []
              : [
            BoxShadow(
              color: widget.shadowColor.withValues(alpha: 0.50),
              blurRadius: 0,
              offset: const Offset(0, 4),
            ),
            BoxShadow(
              color: widget.gradient[0].withValues(alpha: 0.22),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(children: [
          // Shine
          Positioned(
            top: 0, left: 0, right: 0,
            child: Container(
              height: 14,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  Colors.white.withValues(alpha: widget.enabled ? 0.24 : 0.0),
                  Colors.white.withValues(alpha: 0.0),
                ], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(16)),
              ),
            ),
          ),
          Center(
            child: Text(
              widget.label,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 15,
                color: widget.enabled ? Colors.white : AppTheme.disabledText,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

// ── Max value input formatter ────────────────────────────────
class _MaxValueFormatter extends TextInputFormatter {
  final int max;
  const _MaxValueFormatter(this.max);

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue old, TextEditingValue newVal) {
    if (newVal.text.isEmpty) return newVal;
    final n = int.tryParse(newVal.text);
    if (n == null || n > max) return old;
    return newVal;
  }
}