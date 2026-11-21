// lib/widgets/auto_badge_system.dart
//
// Sistem badge otomatis berdasarkan pencapaian pemain.
// Fitur:
//   • Definisi semua badge (AutoBadgeDef) dengan kondisi unlock
//   • AutoBadgeEvaluator: cek badge mana saja yang sudah unlock
//   • BadgeShowcaseCard: widget grid badge di halaman profil
//   • NewBadgeToast: notifikasi pop-up saat badge baru terbuka
//   • checkAndAwardBadges(): dipanggil setelah game selesai untuk
//     menyimpan badge baru ke kolom `badge_id` di Supabase

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';
import 'package:guessinchat/app_theme.dart';

// ─────────────────────────────────────────────────────────────
// BADGE DEFINITION
// ─────────────────────────────────────────────────────────────

class AutoBadgeDef {
  final String id;
  final String emoji;
  final String name;
  final String description;
  final Color color;
  final _BadgeTier tier;

  /// Kembalikan true jika pemain memenuhi syarat
  final bool Function(UserProfile p) condition;

  const AutoBadgeDef({
    required this.id,
    required this.emoji,
    required this.name,
    required this.description,
    required this.color,
    required this.tier,
    required this.condition,
  });
}

enum _BadgeTier { bronze, silver, gold, special }

// ─────────────────────────────────────────────────────────────
// SEMUA BADGE
// ─────────────────────────────────────────────────────────────

final kAutoBadges = <AutoBadgeDef>[
  // ── Permainan ─────────────────────────────────────────────
  AutoBadgeDef(
    id: 'first_game',
    emoji: '🎮',
    name: 'Debut!',
    description: 'Selesaikan game pertamamu',
    color: AppTheme.primary,
    tier: _BadgeTier.bronze,
    condition: (p) => p.totalGames >= 1,
  ),
  AutoBadgeDef(
    id: 'game_5',
    emoji: '🔁',
    name: 'Kecanduan',
    description: 'Selesaikan 5 game',
    color: AppTheme.sky,
    tier: _BadgeTier.bronze,
    condition: (p) => p.totalGames >= 5,
  ),
  AutoBadgeDef(
    id: 'game_25',
    emoji: '🏃',
    name: 'Maraton',
    description: 'Selesaikan 25 game',
    color: AppTheme.emerald,
    tier: _BadgeTier.silver,
    condition: (p) => p.totalGames >= 25,
  ),
  AutoBadgeDef(
    id: 'game_100',
    emoji: '💯',
    name: 'Centurion',
    description: 'Selesaikan 100 game',
    color: AppTheme.warningAmber,
    tier: _BadgeTier.gold,
    condition: (p) => p.totalGames >= 100,
  ),

  // ── Jawaban Benar ─────────────────────────────────────────
  AutoBadgeDef(
    id: 'correct_10',
    emoji: '✅',
    name: 'Pemula Handal',
    description: 'Jawab 10 soal dengan benar',
    color: AppTheme.success,
    tier: _BadgeTier.bronze,
    condition: (p) => p.totalCorrect >= 10,
  ),
  AutoBadgeDef(
    id: 'correct_50',
    emoji: '🎯',
    name: 'Tepat Sasaran',
    description: 'Jawab 50 soal dengan benar',
    color: AppTheme.emerald,
    tier: _BadgeTier.silver,
    condition: (p) => p.totalCorrect >= 50,
  ),
  AutoBadgeDef(
    id: 'correct_200',
    emoji: '🧠',
    name: 'Jenius',
    description: 'Jawab 200 soal dengan benar',
    color: AppTheme.purple,
    tier: _BadgeTier.gold,
    condition: (p) => p.totalCorrect >= 200,
  ),
  AutoBadgeDef(
    id: 'correct_500',
    emoji: '🌌',
    name: 'Omniscient',
    description: 'Jawab 500 soal dengan benar',
    color: AppTheme.primaryDark,
    tier: _BadgeTier.special,
    condition: (p) => p.totalCorrect >= 500,
  ),

  // ── Akurasi ───────────────────────────────────────────────
  AutoBadgeDef(
    id: 'acc_60',
    emoji: '📈',
    name: 'On Track',
    description: 'Raih akurasi ≥60% (min. 10 soal)',
    color: AppTheme.sky,
    tier: _BadgeTier.bronze,
    condition: (p) =>
    p.totalAnswered >= 10 && (p.accuracy ?? 0) >= 60,
  ),
  AutoBadgeDef(
    id: 'acc_80',
    emoji: '💎',
    name: 'Presisi',
    description: 'Raih akurasi ≥80% (min. 30 soal)',
    color: AppTheme.cyan,
    tier: _BadgeTier.silver,
    condition: (p) =>
    p.totalAnswered >= 30 && (p.accuracy ?? 0) >= 80,
  ),
  AutoBadgeDef(
    id: 'acc_95',
    emoji: '🔱',
    name: 'Perfect Mind',
    description: 'Raih akurasi ≥95% (min. 50 soal)',
    color: AppTheme.warningAmber,
    tier: _BadgeTier.gold,
    condition: (p) =>
    p.totalAnswered >= 50 && (p.accuracy ?? 0) >= 95,
  ),

  // ── Skor ─────────────────────────────────────────────────
  AutoBadgeDef(
    id: 'score_50',
    emoji: '⭐',
    name: 'Star Player',
    description: 'Kumpulkan 50 poin',
    color: AppTheme.warning,
    tier: _BadgeTier.bronze,
    condition: (p) => p.totalScore >= 50,
  ),
  AutoBadgeDef(
    id: 'score_200',
    emoji: '🌟',
    name: 'Rising Legend',
    description: 'Kumpulkan 200 poin',
    color: AppTheme.orangeLight,
    tier: _BadgeTier.silver,
    condition: (p) => p.totalScore >= 200,
  ),
  AutoBadgeDef(
    id: 'score_500',
    emoji: '🏆',
    name: 'Champion',
    description: 'Kumpulkan 500 poin',
    color: AppTheme.warningAmber,
    tier: _BadgeTier.gold,
    condition: (p) => p.totalScore >= 500,
  ),
  AutoBadgeDef(
    id: 'score_1000',
    emoji: '👑',
    name: 'Sang Raja',
    description: 'Kumpulkan 1000 poin',
    color: AppTheme.error,
    tier: _BadgeTier.special,
    condition: (p) => p.totalScore >= 1000,
  ),

  // ── Special ───────────────────────────────────────────────
  AutoBadgeDef(
    id: 'answered_100',
    emoji: '📚',
    name: 'Kutu Buku',
    description: 'Jawab 100 soal (benar/salah)',
    color: AppTheme.slateIndigo,
    tier: _BadgeTier.silver,
    condition: (p) => p.totalAnswered >= 100,
  ),
  AutoBadgeDef(
    id: 'no_wrong',
    emoji: '🌸',
    name: 'Flawless',
    description: 'Jawab 20+ soal tanpa pernah salah',
    color: AppTheme.pink,
    tier: _BadgeTier.special,
    condition: (p) =>
    p.totalAnswered >= 20 && p.totalCorrect == p.totalAnswered,
  ),
];

// ─────────────────────────────────────────────────────────────
// EVALUATOR
// ─────────────────────────────────────────────────────────────

class AutoBadgeEvaluator {
  /// Kembalikan list badge yang SUDAH di-unlock pemain
  static List<AutoBadgeDef> unlocked(UserProfile p) =>
      kAutoBadges.where((b) => b.condition(p)).toList();

  /// Kembalikan badge baru yang BARU SAJA terbuka
  /// (bandingkan state sebelum dan sesudah game)
  static List<AutoBadgeDef> newlyUnlocked(
      UserProfile before, UserProfile after) {
    final prev = unlocked(before).map((b) => b.id).toSet();
    return unlocked(after).where((b) => !prev.contains(b.id)).toList();
  }
}

// ─────────────────────────────────────────────────────────────
// SAVE BADGE TO SUPABASE
// Simpan badge terbaru (tertinggi tier) ke kolom badge_id profil.
// Panggil ini setelah update stats selesai.
// ─────────────────────────────────────────────────────────────

Future<void> checkAndAwardBadges({
  required UserProfile profile,
  required BuildContext context,
  required String userId,
}) async {
  final sb = Supabase.instance.client;
  final earned = AutoBadgeEvaluator.unlocked(profile);
  if (earned.isEmpty) return;

  // Pilih badge tertinggi tier sebagai display badge
  const tierOrder = [
    _BadgeTier.special,
    _BadgeTier.gold,
    _BadgeTier.silver,
    _BadgeTier.bronze
  ];
  AutoBadgeDef? best;
  for (final tier in tierOrder) {
    final inTier = earned.where((b) => b.tier == tier).toList();
    if (inTier.isNotEmpty) {
      best = inTier.last;
      break;
    }
  }
  if (best == null) return;

  // Simpan ke Supabase hanya jika berubah
  if (profile.badgeId != best.id) {
    await sb
        .from('profiles')
        .update({'badge_id': best.id})
        .eq('id', userId)
        .catchError((e) => debugPrint('badge update error: $e'));
  }
}

// ─────────────────────────────────────────────────────────────
// BADGE SHOWCASE CARD (untuk profil)
// ─────────────────────────────────────────────────────────────

class BadgeShowcaseCard extends StatefulWidget {
  final UserProfile profile;
  final Color accentColor;

  const BadgeShowcaseCard({
    super.key,
    required this.profile,
    required this.accentColor,
  });

  @override
  State<BadgeShowcaseCard> createState() => _BadgeShowcaseCardState();
}

class _BadgeShowcaseCardState extends State<BadgeShowcaseCard> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.accentColor;
    final dark = _darken(color, 0.18);
    final earned = AutoBadgeEvaluator.unlocked(widget.profile);
    final locked =
    kAutoBadges.where((b) => !earned.contains(b)).toList();
    final displayEarned =
    _showAll ? earned : earned.take(6).toList();
    final displayLocked =
    _showAll ? locked.take(4).toList() : <AutoBadgeDef>[];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.18)),
        boxShadow: [
          BoxShadow(
              color: dark.withValues(alpha: 0.30),
              blurRadius: 0,
              offset: const Offset(0, 5)),
          BoxShadow(
              color: color.withValues(alpha: 0.10),
              blurRadius: 18,
              offset: const Offset(0, 8)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Header
          Row(children: [
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'PENCAPAIAN',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  color: color,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.success.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${earned.length}/${kAutoBadges.length} terbuka',
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.success,
                ),
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () => setState(() => _showAll = !_showAll),
              child: Text(
                _showAll ? 'Tutup' : 'Lihat semua',
                style: TextStyle(
                  fontSize: 11,
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ]),

          const SizedBox(height: 14),

          // Progress bar total
          _ProgressBar(
            progress: earned.length / kAutoBadges.length,
            color: color,
          ),

          const SizedBox(height: 16),

          if (earned.isEmpty)
            _EmptyBadge(color: color)
          else ...[
            // Earned badges grid
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: displayEarned
                  .map((b) => _BadgeTile(badge: b, unlocked: true))
                  .toList(),
            ),

            // Locked preview
            if (displayLocked.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: Divider(color: AppTheme.border, height: 1)),
                const SizedBox(width: 8),
                Text('Selanjutnya',
                    style: TextStyle(
                        fontSize: 10,
                        color: AppTheme.textHint,
                        fontWeight: FontWeight.w600)),
                const SizedBox(width: 8),
                Expanded(
                    child: Divider(color: AppTheme.border, height: 1)),
              ]),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: displayLocked
                    .map((b) => _BadgeTile(badge: b, unlocked: false))
                    .toList(),
              ),
            ],
          ],

          // Show hint if not all shown
          if (!_showAll && earned.length > 6) ...[
            const SizedBox(height: 10),
            Center(
              child: Text(
                '+${earned.length - 6} badge lagi',
                style: TextStyle(
                  fontSize: 11,
                  color: color.withValues(alpha: 0.7),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final double progress;
  final Color color;
  const _ProgressBar({required this.progress, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(
          '${(progress * 100).toStringAsFixed(0)}% koleksi terbuka',
          style: const TextStyle(
            fontSize: 11,
            color: AppTheme.textHint,
            fontWeight: FontWeight.w600,
          ),
        ),
      ]),
      const SizedBox(height: 6),
      Container(
        height: 8,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(6),
        ),
        child: FractionallySizedBox(
          widthFactor: progress.clamp(0.0, 1.0),
          alignment: Alignment.centerLeft,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: [color.withValues(alpha: 0.7), color]),
              borderRadius: BorderRadius.circular(6),
              boxShadow: [
                BoxShadow(
                    color: color.withValues(alpha: 0.4),
                    blurRadius: 4,
                    offset: const Offset(2, 0))
              ],
            ),
          ),
        ),
      ),
    ]);
  }
}

class _BadgeTile extends StatefulWidget {
  final AutoBadgeDef badge;
  final bool unlocked;
  const _BadgeTile({required this.badge, required this.unlocked});

  @override
  State<_BadgeTile> createState() => _BadgeTileState();
}

class _BadgeTileState extends State<_BadgeTile>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  OverlayEntry? _tooltip;

  @override
  void dispose() {
    _tooltip?.remove();
    super.dispose();
  }

  void _showTooltip(BuildContext context) {
    _tooltip?.remove();
    final box = context.findRenderObject() as RenderBox;
    final pos = box.localToGlobal(Offset.zero);
    final size = box.size;

    _tooltip = OverlayEntry(
      builder: (_) => Positioned(
        left: pos.dx - 50,
        top: pos.dy - 72,
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: 180,
            padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.textDark,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 12)
              ],
            ),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.badge.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    widget.badge.description,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 10,
                    ),
                  ),
                ]),
          ),
        ),
      ),
    );
    Overlay.of(context).insert(_tooltip!);
    Future.delayed(const Duration(seconds: 2), () {
      _tooltip?.remove();
      _tooltip = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final badge = widget.badge;
    final isUnlocked = widget.unlocked;
    final c = isUnlocked ? badge.color : AppTheme.textMuted;

    return GestureDetector(
      onTapDown: (_) {
        setState(() => _pressed = true);
        HapticFeedback.selectionClick();
      },
      onTapUp: (_) {
        setState(() => _pressed = false);
        _showTooltip(context);
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.88 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          width: 64,
          height: 72,
          decoration: BoxDecoration(
            color: isUnlocked ? c.withValues(alpha: 0.08) : AppTheme.background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isUnlocked
                  ? c.withValues(alpha: 0.30)
                  : AppTheme.border,
              width: 1.5,
            ),
          ),
          child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                isUnlocked
                    ? Text(badge.emoji,
                    style: const TextStyle(fontSize: 24))
                    : Text('🔒',
                    style: TextStyle(
                        fontSize: 20,
                        color: AppTheme.textMuted
                            .withValues(alpha: 0.5))),
                const SizedBox(height: 4),
                Text(
                  badge.name,
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                    color: isUnlocked ? c : AppTheme.textMuted,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                // Tier dot
                const SizedBox(height: 3),
                _TierDot(tier: badge.tier, unlocked: isUnlocked),
              ]),
        ),
      ),
    );
  }
}

class _TierDot extends StatelessWidget {
  final _BadgeTier tier;
  final bool unlocked;
  const _TierDot({required this.tier, required this.unlocked});

  Color get _color {
    if (!unlocked) return AppTheme.textMuted;
    switch (tier) {
      case _BadgeTier.bronze:
        return AppTheme.warningBrown;
      case _BadgeTier.silver:
        return AppTheme.textSecondary;
      case _BadgeTier.gold:
        return AppTheme.warningAmber;
      case _BadgeTier.special:
        return AppTheme.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _color,
      ),
    );
  }
}

class _EmptyBadge extends StatelessWidget {
  final Color color;
  const _EmptyBadge({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      alignment: Alignment.center,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('🎖️', style: TextStyle(fontSize: 28, color: AppTheme.textMuted)),
        const SizedBox(height: 6),
        const Text(
          'Mulai bermain untuk dapat badge pertamamu!',
          style: TextStyle(
              fontSize: 11, color: AppTheme.textHint, fontWeight: FontWeight.w600),
          textAlign: TextAlign.center,
        ),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// NEW BADGE TOAST (overlay notifikasi)
// ─────────────────────────────────────────────────────────────

class NewBadgeToast extends StatefulWidget {
  final AutoBadgeDef badge;
  final VoidCallback onDismiss;

  const NewBadgeToast(
      {super.key, required this.badge, required this.onDismiss});

  static void show(BuildContext context, AutoBadgeDef badge) {
    OverlayEntry? entry;
    entry = OverlayEntry(
      builder: (_) => NewBadgeToast(
        badge: badge,
        onDismiss: () {
          entry?.remove();
        },
      ),
    );
    Overlay.of(context).insert(entry);
    Future.delayed(const Duration(seconds: 4), () {
      entry?.remove();
    });
  }

  @override
  State<NewBadgeToast> createState() => _NewBadgeToastState();
}

class _NewBadgeToastState extends State<NewBadgeToast>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _slide;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _slide = Tween<double>(begin: -80, end: 0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack));
    _fade =
        CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _ctrl.forward();
    HapticFeedback.mediumImpact();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safeTop = MediaQuery.of(context).padding.top;
    return Positioned(
      top: safeTop + 16,
      left: 20,
      right: 20,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, _slide.value),
          child: Opacity(opacity: _fade.value, child: child),
        ),
        child: GestureDetector(
          onTap: widget.onDismiss,
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.textDark,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                    color: widget.badge.color.withValues(alpha: 0.5),
                    width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: widget.badge.color.withValues(alpha: 0.25),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color:
                    widget.badge.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: widget.badge.color.withValues(alpha: 0.4)),
                  ),
                  child: Center(
                    child: Text(widget.badge.emoji,
                        style: const TextStyle(fontSize: 22)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: widget.badge.color
                                .withValues(alpha: 0.20),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '🏅 BADGE BARU!',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              color: widget.badge.color,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.badge.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          widget.badge.description,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 11,
                          ),
                        ),
                      ]),
                ),
                const SizedBox(width: 8),
                Text('✕',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.4),
                        fontSize: 14)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// HELPER
// ─────────────────────────────────────────────────────────────

Color _darken(Color c, [double amt = 0.18]) =>
    HSLColor.fromColor(c)
        .withLightness(
        (HSLColor.fromColor(c).lightness - amt).clamp(0.0, 1.0))
        .toColor();