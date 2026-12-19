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

import 'package:flutter/material.dart';
import '../theme/arcade.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';
import 'package:guessinchat/app_theme.dart';
import 'package:guessinchat/theme/war_diary_theme.dart';
import 'package:guessinchat/widgets/game_art.dart';

// ─────────────────────────────────────────────────────────────
// BADGE DEFINITION
// ─────────────────────────────────────────────────────────────

class AutoBadgeDef {
  final String id;
  final String emoji;
  final String name;
  final String description;
  final Color color;
  final AutoBadgeTier tier;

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

enum AutoBadgeTier { bronze, silver, gold, special }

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
    tier: AutoBadgeTier.bronze,
    condition: (p) => p.totalGames >= 1,
  ),
  AutoBadgeDef(
    id: 'game_5',
    emoji: '🔁',
    name: 'Kecanduan',
    description: 'Selesaikan 5 game',
    color: AppTheme.sky,
    tier: AutoBadgeTier.bronze,
    condition: (p) => p.totalGames >= 5,
  ),
  AutoBadgeDef(
    id: 'game_25',
    emoji: '🏃',
    name: 'Maraton',
    description: 'Selesaikan 25 game',
    color: AppTheme.emerald,
    tier: AutoBadgeTier.silver,
    condition: (p) => p.totalGames >= 25,
  ),
  AutoBadgeDef(
    id: 'game_100',
    emoji: '💯',
    name: 'Centurion',
    description: 'Selesaikan 100 game',
    color: AppTheme.warningAmber,
    tier: AutoBadgeTier.gold,
    condition: (p) => p.totalGames >= 100,
  ),

  // ── Jawaban Benar ─────────────────────────────────────────
  AutoBadgeDef(
    id: 'correct_10',
    emoji: '✅',
    name: 'Pemula Handal',
    description: 'Jawab 10 soal dengan benar',
    color: AppTheme.success,
    tier: AutoBadgeTier.bronze,
    condition: (p) => p.totalCorrect >= 10,
  ),
  AutoBadgeDef(
    id: 'correct_50',
    emoji: '🎯',
    name: 'Tepat Sasaran',
    description: 'Jawab 50 soal dengan benar',
    color: AppTheme.emerald,
    tier: AutoBadgeTier.silver,
    condition: (p) => p.totalCorrect >= 50,
  ),
  AutoBadgeDef(
    id: 'correct_200',
    emoji: '🧠',
    name: 'Jenius',
    description: 'Jawab 200 soal dengan benar',
    color: AppTheme.purple,
    tier: AutoBadgeTier.gold,
    condition: (p) => p.totalCorrect >= 200,
  ),
  AutoBadgeDef(
    id: 'correct_500',
    emoji: '🌌',
    name: 'Omniscient',
    description: 'Jawab 500 soal dengan benar',
    color: AppTheme.primaryDark,
    tier: AutoBadgeTier.special,
    condition: (p) => p.totalCorrect >= 500,
  ),

  // ── Akurasi ───────────────────────────────────────────────
  AutoBadgeDef(
    id: 'acc_60',
    emoji: '📈',
    name: 'On Track',
    description: 'Raih akurasi ≥60% (min. 10 soal)',
    color: AppTheme.sky,
    tier: AutoBadgeTier.bronze,
    condition: (p) =>
    p.totalAnswered >= 10 && (p.accuracy ?? 0) >= 60,
  ),
  AutoBadgeDef(
    id: 'acc_80',
    emoji: '💎',
    name: 'Presisi',
    description: 'Raih akurasi ≥80% (min. 30 soal)',
    color: AppTheme.cyan,
    tier: AutoBadgeTier.silver,
    condition: (p) =>
    p.totalAnswered >= 30 && (p.accuracy ?? 0) >= 80,
  ),
  AutoBadgeDef(
    id: 'acc_95',
    emoji: '🔱',
    name: 'Perfect Mind',
    description: 'Raih akurasi ≥95% (min. 50 soal)',
    color: AppTheme.warningAmber,
    tier: AutoBadgeTier.gold,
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
    tier: AutoBadgeTier.bronze,
    condition: (p) => p.totalScore >= 50,
  ),
  AutoBadgeDef(
    id: 'score_200',
    emoji: '🌟',
    name: 'Rising Legend',
    description: 'Kumpulkan 200 poin',
    color: AppTheme.orangeLight,
    tier: AutoBadgeTier.silver,
    condition: (p) => p.totalScore >= 200,
  ),
  AutoBadgeDef(
    id: 'score_500',
    emoji: '🏆',
    name: 'Champion',
    description: 'Kumpulkan 500 poin',
    color: AppTheme.warningAmber,
    tier: AutoBadgeTier.gold,
    condition: (p) => p.totalScore >= 500,
  ),
  AutoBadgeDef(
    id: 'score_1000',
    emoji: '👑',
    name: 'Sang Raja',
    description: 'Kumpulkan 1000 poin',
    color: AppTheme.error,
    tier: AutoBadgeTier.special,
    condition: (p) => p.totalScore >= 1000,
  ),

  // ── Special ───────────────────────────────────────────────
  AutoBadgeDef(
    id: 'answered_100',
    emoji: '📚',
    name: 'Kutu Buku',
    description: 'Jawab 100 soal (benar/salah)',
    color: AppTheme.slateIndigo,
    tier: AutoBadgeTier.silver,
    condition: (p) => p.totalAnswered >= 100,
  ),
  AutoBadgeDef(
    id: 'no_wrong',
    emoji: '🌸',
    name: 'Flawless',
    description: 'Jawab 20+ soal tanpa pernah salah',
    color: AppTheme.pink,
    tier: AutoBadgeTier.special,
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
    AutoBadgeTier.special,
    AutoBadgeTier.gold,
    AutoBadgeTier.silver,
    AutoBadgeTier.bronze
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
    final earned = AutoBadgeEvaluator.unlocked(widget.profile);
    final locked = kAutoBadges.where((b) => !earned.contains(b)).toList();
    final displayEarned = _showAll ? earned : earned.take(6).toList();
    final displayLocked =
    _showAll ? locked.take(4).toList() : <AutoBadgeDef>[];

    return Container(
      decoration: Arcade.stage(),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Pencapaian', style: Arcade.title(21)),
        const SizedBox(height: 8),
        Row(children: [
          Text(
            '${earned.length}/${kAutoBadges.length} terbuka',
            style: WD.hand(size: 20, color: Arcade.mint),
          ),
          const Spacer(),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _showAll = !_showAll),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                _showAll ? 'Tutup ▴' : 'Lihat semua ▾',
                style: WD.heading(size: 15, color: Arcade.gold),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 4),
        _ProgressBar(
          progress: kAutoBadges.isEmpty ? 0 : earned.length / kAutoBadges.length,
          color: color,
        ),
        const SizedBox(height: 16),
        if (earned.isEmpty)
          _EmptyBadge(color: color)
        else ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: displayEarned
                .map((b) => _BadgeTile(badge: b, unlocked: true))
                .toList(),
          ),
          if (displayLocked.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(children: [
              const Expanded(child: Divider(color: WD.edge, height: 1)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text('Selanjutnya',
                    style: WD.typed(size: 11, color: Arcade.ice)),
              ),
              const Expanded(child: Divider(color: WD.edge, height: 1)),
            ]),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: displayLocked
                  .map((b) => _BadgeTile(badge: b, unlocked: false))
                  .toList(),
            ),
          ],
        ],
        if (!_showAll && earned.length > 6) ...[
          const SizedBox(height: 10),
          Center(
            child: Text(
              '+${earned.length - 6} lencana lagi',
              style: WD.hand(size: 18, color: Arcade.ice),
            ),
          ),
        ],
      ]),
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
      Text(
        '${(progress * 100).toStringAsFixed(0)}% koleksi terbuka',
        style: WD.typed(size: 11, color: Arcade.ice),
      ),
      const SizedBox(height: 6),
      Container(
        height: 14,
        decoration: BoxDecoration(
          color: Arcade.deep,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: WD.edge, width: 1.2),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: progress.clamp(0.0, 1.0),
              heightFactor: 1,
              child: ColoredBox(color: color.withValues(alpha: 0.85)),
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
              color: WD.wood,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: WD.edge),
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
                    style: WD.heading(size: 16, color: WD.paperLight),
                  ),
                  Text(
                    widget.badge.description,
                    style: WD.typed(size: 10.5, color: WD.paperDark),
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
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          width: 68,
          height: 78,
          decoration: BoxDecoration(
            color: isUnlocked ? Arcade.violet : Arcade.deep.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: isUnlocked ? Arcade.mint : WD.edge,
              width: isUnlocked ? 1.8 : 1.2,
            ),
          ),
          child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                isUnlocked
                    ? EmojiText(badge.emoji, style: const TextStyle(fontSize: 24))
                    : Opacity(
                  opacity: 0.5,
                  child: const EmojiText('🔒', style: TextStyle(fontSize: 20)),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Text(
                    badge.name,
                    style: WD.typed(
                      size: 9,
                      color: isUnlocked ? Colors.white : Arcade.ice,
                    ).copyWith(height: 1.15),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 3),
                _TierDot(tier: badge.tier, unlocked: isUnlocked),
              ]),
        ),
      ),
    );
  }
}

class _TierDot extends StatelessWidget {
  final AutoBadgeTier tier;
  final bool unlocked;
  const _TierDot({required this.tier, required this.unlocked});

  Color get _color {
    if (!unlocked) return AppTheme.textMuted;
    switch (tier) {
      case AutoBadgeTier.bronze:
        return AppTheme.warningBrown;
      case AutoBadgeTier.silver:
        return AppTheme.textSecondary;
      case AutoBadgeTier.gold:
        return AppTheme.warningAmber;
      case AutoBadgeTier.special:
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
      height: 90,
      alignment: Alignment.center,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const EmojiText('🎖️', style: TextStyle(fontSize: 28)),
        const SizedBox(height: 6),
        Text(
          'Mulai bermain untuk meraih lencana pertamamu.',
          style: WD.hand(size: 20, color: Arcade.ice),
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
                color: WD.wood,
                borderRadius: BorderRadius.circular(13),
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
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                        color: widget.badge.color.withValues(alpha: 0.4)),
                  ),
                  child: Center(
                    child: EmojiText(widget.badge.emoji,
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
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: EmojiText(
                            '🏅 LENCANA BARU!',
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
                          style: WD.heading(size: 18, color: WD.paperLight),
                        ),
                        Text(
                          widget.badge.description,
                          style: WD.typed(size: 11, color: WD.paperDark),
                        ),
                      ]),
                ),
                const SizedBox(width: 8),
                EmojiText('✕',
                    style: TextStyle(
                        color: WD.paperDark,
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