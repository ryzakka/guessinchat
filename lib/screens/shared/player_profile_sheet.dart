// lib/screens/chat/player_profile_sheet.dart
//
// ╔══════════════════════════════════════════════════════════╗
// ║  SUNNY QUIZ ARENA — Player Profile Sheet v4             ║
// ║  Hero Banner · Accuracy Ring · Stats · Insight          ║
// ║  Redesign: Light Gamification · Hard Shadow · Energik   ║
// ╚══════════════════════════════════════════════════════════╝

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:guessinchat/models/user_profile.dart';
import 'package:guessinchat/screens/profile/edit_profile_screen.dart';
import 'package:guessinchat/app_theme.dart';
import 'package:guessinchat/widgets/game_art.dart';

// ══════════════════════════════════════════════════════════════
// ENTRY POINT
// ══════════════════════════════════════════════════════════════

Future<void> showPlayerProfile({
  required BuildContext context,
  required String playerName,
  required String senderId,
  required Color fallbackColor,
  required String fallbackInitials,
}) async {
  final sb = Supabase.instance.client;

  Map<String, dynamic>? profileData;
  try {
    if (senderId.isNotEmpty && senderId != 'bot') {
      profileData = await sb
          .from('profiles')
          .select()
          .eq('id', senderId)
          .maybeSingle();
    }
    profileData ??= await sb
        .from('profiles')
        .select()
        .eq('display_name', playerName)
        .maybeSingle();
  } catch (e) {
    debugPrint('Gagal fetch profil: $e');
  }

  if (!context.mounted) return;

  int totalScore = 0;
  if (profileData != null) {
    try {
      final userId = profileData['id'] as String?;
      if (userId != null && userId.isNotEmpty) {
        final rows =
        await sb.from('scores').select('score').eq('user_id', userId);
        for (final row in (rows as List)) {
          totalScore += (row['score'] as int? ?? 0);
        }
      }
    } catch (_) {}
  }

  if (!context.mounted) return;

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    enableDrag: true,
    useSafeArea: true,
    builder: (_) => PlayerProfileSheet(
      playerName: playerName,
      profileData: profileData,
      totalScore: totalScore,
      fallbackColor: fallbackColor,
      fallbackInitials: fallbackInitials,
    ),
  );
}

// ══════════════════════════════════════════════════════════════
// WIDGET UTAMA
// ══════════════════════════════════════════════════════════════

class PlayerProfileSheet extends StatefulWidget {
  final String playerName;
  final Map<String, dynamic>? profileData;
  final int totalScore;
  final Color fallbackColor;
  final String fallbackInitials;
  final Color? avatarColor;
  final String? initials;

  const PlayerProfileSheet({
    super.key,
    required this.playerName,
    required this.profileData,
    required this.totalScore,
    Color? fallbackColor,
    String? fallbackInitials,
    this.avatarColor,
    this.initials,
  })  : fallbackColor = fallbackColor ?? const Color(0xFF2B9AA1),
        fallbackInitials = fallbackInitials ?? '?';

  @override
  State<PlayerProfileSheet> createState() => _PlayerProfileSheetState();
}

class _PlayerProfileSheetState extends State<PlayerProfileSheet>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _ringCtrl;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;
  late final Animation<double> _ringAnim;

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 420));
    _ringCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));

    _fadeAnim = CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut);
    _slideAnim =
        Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero).animate(
            CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutCubic));
    _ringAnim =
        CurvedAnimation(parent: _ringCtrl, curve: Curves.easeOutCubic);

    _entryCtrl.forward();
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _ringCtrl.forward();
    });
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _ringCtrl.dispose();
    super.dispose();
  }

  // ── Helpers ───────────────────────────────────────────────
  Color get _avatarColor {
    if (widget.avatarColor != null) return widget.avatarColor!;
    final hex = widget.profileData?['avatar_color'] as String?;
    if (hex != null) {
      try {
        return Color(int.parse(hex.replaceFirst('#', '0xFF')));
      } catch (_) {}
    }
    return widget.fallbackColor;
  }

  String get _emoji {
    if (widget.initials != null && _isEmoji(widget.initials!)) {
      return widget.initials!;
    }
    return widget.profileData?['avatar_emoji'] as String? ??
        widget.fallbackInitials;
  }

  bool _isEmoji(String s) => s.runes.isNotEmpty && s.runes.first > 255;

  UserProfile? get _profile => widget.profileData != null
      ? UserProfile.fromJson(widget.profileData!).withScore(widget.totalScore)
      : null;

  // Level system
  static final _kLevels = [
    {'min': 0,    'next': 5,    'badge': 'ROOKIE',      'emoji': '🌱', 'title': 'Rookie',       'color': AppTheme.textHint},
    {'min': 5,    'next': 15,   'badge': 'CADET',       'emoji': '🎯', 'title': 'Kadet Kuis',   'color': AppTheme.textSecondary},
    {'min': 15,   'next': 30,   'badge': 'RISING',      'emoji': '⚡', 'title': 'Rising Star',  'color': AppTheme.sky},
    {'min': 30,   'next': 50,   'badge': 'SKILLED',     'emoji': '🔵', 'title': 'Skilled',      'color': Color(0xFF3B82F6)},
    {'min': 50,   'next': 75,   'badge': 'EXPERT',      'emoji': '🟣', 'title': 'Expert',       'color': AppTheme.purple},
    {'min': 75,   'next': 100,  'badge': 'ACE',         'emoji': '🌟', 'title': 'Ace',          'color': AppTheme.warningAmber},
    {'min': 100,  'next': 150,  'badge': 'PRO',         'emoji': '🏅', 'title': 'Pro Player',   'color': AppTheme.orange},
    {'min': 150,  'next': 200,  'badge': 'ELITE',       'emoji': '💎', 'title': 'Elite',        'color': AppTheme.cyan},
    {'min': 200,  'next': 300,  'badge': 'MASTER',      'emoji': '👑', 'title': 'Quiz Master',  'color': AppTheme.error},
    {'min': 300,  'next': 500,  'badge': 'GRANDMASTER', 'emoji': '🔱', 'title': 'Grand Master', 'color': AppTheme.primaryDark},
    {'min': 500,  'next': 1000, 'badge': 'CHAMPION',    'emoji': '🏆', 'title': 'Champion',     'color': AppTheme.warning},
    {'min': 1000, 'next': 9999, 'badge': 'LEGEND',      'emoji': '🌌', 'title': 'Legendary',    'color': AppTheme.primary},
  ];

  Map<String, dynamic> _getLevel(int v) {
    var r = _kLevels.first;
    for (final l in _kLevels) {
      if (v >= (l['min'] as int)) r = l;
    }
    return r;
  }

  // ══════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final p = _profile;
    final color = _avatarColor;
    final colorDark = HSLColor.fromColor(color)
        .withLightness(
        (HSLColor.fromColor(color).lightness - 0.18).clamp(0.0, 1.0))
        .toColor();
    final frame = kFrames.firstWhere(
          (f) => f.id == (p?.avatarFrame ?? 'none'),
      orElse: () => kFrames[0],
    );
    final level = p != null ? _getLevel(p.totalCorrect) : _kLevels.first;
    final lvlColor = level['color'] as Color;
    final accuracy = p?.accuracy;

    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: DraggableScrollableSheet(
          initialChildSize: 0.75,
          maxChildSize: 0.93,
          minChildSize: 0.45,
          snap: true,
          snapSizes: const [0.75, 0.93],
          builder: (_, scrollCtrl) => Container(
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(10)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 36,
                  offset: const Offset(0, -8),
                ),
              ],
            ),
            child: Column(children: [
              // Handle pill — gradient accent
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Container(
                  width: 40, height: 4.5,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [color, colorDark]),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),

              Expanded(
                child: CustomScrollView(
                  controller: scrollCtrl,
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _buildHero(color, colorDark, frame, p, level, lvlColor),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          if (p != null) ...[
                            const SizedBox(height: 22),
                            _buildAccuracyRingSection(p, color, colorDark, accuracy),
                            const SizedBox(height: 14),
                            _buildStatsGrid(p, color),
                            const SizedBox(height: 14),
                            _buildInsightCard(p, color, colorDark),
                          ] else ...[
                            const SizedBox(height: 22),
                            _buildGuestCard(),
                          ],
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  // ── Hero ─────────────────────────────────────────────────
  Widget _buildHero(
      Color color,
      Color colorDark,
      dynamic frame,
      UserProfile? p,
      Map<String, dynamic> level,
      Color lvlColor,
      ) {
    final badge = p != null && p.badgeId != 'none'
        ? kBadges.firstWhere((b) => b.id == p.badgeId,
        orElse: () => kBadges[0])
        : null;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Gradient banner — light top, accent bottom
        Container(
          height: 160,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color.withValues(alpha: 0.85),
                colorDark,
                const Color(0xFF1E3A5F),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
          ),
          child: Stack(children: [
            // Shine overlay
            Positioned(
              top: 0, left: 0, right: 0,
              child: Container(
                height: 60,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.14),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(10)),
                ),
              ),
            ),
            // Decorative blobs
            Positioned(
              top: -30, right: -20,
              child: Container(
                width: 130, height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            Positioned(
              bottom: -10, left: 30,
              child: Container(
                width: 70, height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),

            // Close button
            Positioned(
              top: 14, right: 16,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(
                    color: AppTheme.surface.withValues(alpha: 0.20),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.30), width: 1),
                  ),
                  child: const AppIcon(Icons.close_rounded,
                      size: 16, color: Colors.white),
                ),
              ),
            ),

            // Level badge — top left
            Positioned(
              top: 14, left: 16,
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppTheme.surface.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.30), width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.10),
                      blurRadius: 0,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  RankArt(level['title'] as String, size: 18),
                  const SizedBox(width: 5),
                  Text(
                    level['badge'] as String,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8),
                  ),
                ]),
              ),
            ),
          ]),
        ),

        // Avatar overlapping banner
        Positioned(
          top: 92,
          left: 0, right: 0,
          child: Center(
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                // Glow
                Container(
                  width: 106, height: 106,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: color.withValues(alpha: 0.50),
                          blurRadius: 30,
                          spreadRadius: 5),
                    ],
                  ),
                ),
                // Hard shadow ring
                Container(
                  width: 101, height: 101,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colorDark,
                    boxShadow: [
                      BoxShadow(
                        color: colorDark.withValues(alpha: 0.60),
                        blurRadius: 0,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                ),
                // White ring
                Container(
                  width: 98, height: 98,
                  decoration: const BoxDecoration(
                    color: AppTheme.surface,
                    shape: BoxShape.circle,
                  ),
                ),
                ProfileFramedAvatar(
                  emoji: _emoji,
                  color: color,
                  frame: frame,
                  size: 86,
                ),
              ],
            ),
          ),
        ),

        // Name & chips
        Padding(
          padding: const EdgeInsets.only(top: 160 + 60),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                widget.playerName,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.textPrimary,
                  letterSpacing: -0.7,
                  height: 1.1,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),

            if (p?.tagline.isNotEmpty == true) ...[
              const SizedBox(height: 5),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  '"${p!.tagline}"',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.textHint.withValues(alpha: 0.80),
                    fontStyle: FontStyle.italic,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],

            const SizedBox(height: 12),

            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                if (badge != null && badge.id != 'none')
                  _Chip(
                    emoji: badge.emoji,
                    label: badge.label,
                    color: badge.color,
                  ),
              ],
            ),
            const SizedBox(height: 8),
          ]),
        ),
      ],
    );
  }

  // ── Accuracy Ring + side stats ───────────────────────────
  Widget _buildAccuracyRingSection(
      UserProfile p, Color color, Color colorDark, double? accuracy) {
    final acc = accuracy ?? 0.0;
    final Color ringColor;
    if (acc >= 70) ringColor = AppTheme.success;
    else if (acc >= 40) ringColor = AppTheme.warningAmber;
    else ringColor = AppTheme.error;

    final ringDark = HSLColor.fromColor(ringColor)
        .withLightness(
        (HSLColor.fromColor(ringColor).lightness - 0.16).clamp(0.0, 1.0))
        .toColor();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.border, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 0,
            offset: const Offset(0, 3),
          ),
          BoxShadow(
            color: AppTheme.shadow.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(children: [
        // Animated ring
        AnimatedBuilder(
          animation: _ringAnim,
          builder: (_, __) => SizedBox(
            width: 104, height: 104,
            child: CustomPaint(
              painter: _RingPainter(
                progress:
                accuracy != null ? (acc / 100) * _ringAnim.value : 0,
                color: ringColor,
                trackColor: AppTheme.border,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      accuracy != null
                          ? '${(acc * _ringAnim.value).toInt()}%'
                          : '—',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: ringDark,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      'Akurasi',
                      style: TextStyle(
                          fontSize: 9.5,
                          color: ringColor.withValues(alpha: 0.70),
                          fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        const SizedBox(width: 20),

        // Right: breakdown
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _InfoRow(
                emoji: '✅',
                label: 'Jawaban Benar',
                value: '${p.totalCorrect}',
                color: AppTheme.success,
              ),
              const SizedBox(height: 10),
              _InfoRow(
                emoji: '📝',
                label: 'Total Dijawab',
                value: '${p.totalAnswered}',
                color: AppTheme.sky,
              ),
              const SizedBox(height: 10),
              _InfoRow(
                emoji: '🎮',
                label: 'Total Kuis',
                value: '${p.totalGames}',
                color: color,
              ),
            ],
          ),
        ),
      ]),
    );
  }

  // ── Stats grid ───────────────────────────────────────────
  Widget _buildStatsGrid(UserProfile p, Color color) {
    final ratio = p.totalAnswered > 0 ? p.totalCorrect / p.totalAnswered : 0.0;
    final perfEmoji = ratio >= 0.8
        ? '🔥'
        : ratio >= 0.5
        ? '✨'
        : p.totalAnswered == 0
        ? '💤'
        : '💪';

    return Row(children: [
      Expanded(
        child: _StatCard(
          emoji: '⭐',
          value: '${p.totalScore}',
          label: 'Total Poin',
          color: AppTheme.warningAmber,
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: _StatCard(
          emoji: perfEmoji,
          value: p.totalAnswered == 0
              ? '—'
              : '${(ratio * 100).toInt()}%',
          label: 'Performa',
          color: AppTheme.sky,
        ),
      ),
    ]);
  }

  // ── Insight card ─────────────────────────────────────────
  Widget _buildInsightCard(UserProfile p, Color color, Color colorDark) {
    final String emoji;
    final String title;
    final String body;

    if (p.totalGames == 0) {
      emoji = '🌱';
      title = 'Pemain Baru!';
      body = 'Belum pernah ikut kuis. Tantang dia sekarang!';
    } else {
      final acc = p.accuracy;
      if (acc == null) {
        emoji = '💡';
        title = 'Pemain Pasif';
        body = 'Sudah ${p.totalGames}x bergabung tapi belum menjawab.';
      } else if (acc >= 80) {
        emoji = '🏆';
        title = 'Pemain Andal!';
        body = '${acc.toStringAsFixed(0)}% jawaban benar — saingan berat!';
      } else if (acc >= 50) {
        emoji = '📈';
        title = 'Terus Berkembang';
        body = '${p.totalCorrect} dari ${p.totalAnswered} soal dijawab benar.';
      } else {
        emoji = '💪';
        title = 'Masih Belajar';
        body = 'Tapi semangat tidak pernah padam!';
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color, colorDark, const Color(0xFF1E3A5F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: colorDark.withValues(alpha: 0.55),
            blurRadius: 0,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: color.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(children: [
        // Shine
        Positioned(
          top: 0, left: 0, right: 0,
          child: Container(
            height: 28,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.18),
                  Colors.white.withValues(alpha: 0.0),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(22)),
            ),
          ),
        ),
        Row(children: [
          // Icon bubble
          Container(
            width: 52, height: 52,
            decoration: BoxDecoration(
              color: AppTheme.surface.withValues(alpha: 0.18),
              shape: BoxShape.circle,
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 0,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Center(
              child: EmojiText(emoji, style: const TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EmojiText(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ]),
      ]),
    );
  }

  // ── Guest card ─────────────────────────────────────────
  Widget _buildGuestCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(8),
        border:
        Border.all(color: AppTheme.border, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 0,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(children: [
        Container(
          width: 76, height: 76,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppTheme.surfaceSubtle,
                AppTheme.border,
              ],
            ),
            shape: BoxShape.circle,
            border: Border.all(
                color: AppTheme.border, width: 1.5),
          ),
          child:
          const Center(child: EmojiText('👤', style: TextStyle(fontSize: 34))),
        ),
        const SizedBox(height: 16),
        const Text(
          'Profil belum dibuat',
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: AppTheme.textPrimary),
        ),
        const SizedBox(height: 6),
        const Text(
          'Pemain ini belum mengatur profilnya.',
          style: TextStyle(fontSize: 13, color: AppTheme.textHint),
          textAlign: TextAlign.center,
        ),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// RING PAINTER
// ══════════════════════════════════════════════════════════════

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;

  _RingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radius = (size.width - 14) / 2;
    const startAngle = -math.pi / 2;

    // Track
    canvas.drawCircle(
      Offset(cx, cy),
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round,
    );

    // Progress arc
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: radius),
        startAngle,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color;
}

// ══════════════════════════════════════════════════════════════
// MINI WIDGETS
// ══════════════════════════════════════════════════════════════

class _Chip extends StatelessWidget {
  final String emoji;
  final String label;
  final Color color;
  const _Chip({required this.emoji, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final dark = HSLColor.fromColor(color)
        .withLightness(
        (HSLColor.fromColor(color).lightness - 0.15).clamp(0.0, 1.0))
        .toColor();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: color.withValues(alpha: 0.28), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.22),
            blurRadius: 0,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        EmojiText(emoji, style: const TextStyle(fontSize: 13)),
        const SizedBox(width: 6),
        EmojiText(
          label,
          style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: dark,
              letterSpacing: 0.2),
        ),
      ]),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String emoji;
  final String label;
  final String value;
  final Color color;
  const _InfoRow(
      {required this.emoji,
        required this.label,
        required this.value,
        required this.color});

  @override
  Widget build(BuildContext context) {
    final dark = HSLColor.fromColor(color)
        .withLightness(
        (HSLColor.fromColor(color).lightness - 0.14).clamp(0.0, 1.0))
        .toColor();

    return Row(children: [
      Container(
        width: 30, height: 30,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
              color: color.withValues(alpha: 0.22), width: 1.2),
        ),
        child: Center(
            child: EmojiText(emoji, style: const TextStyle(fontSize: 13))),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: EmojiText(label,
            style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w500)),
      ),
      Text(
        value,
        style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: dark,
            letterSpacing: -0.4),
      ),
    ]);
  }
}

class _StatCard extends StatelessWidget {
  final String emoji;
  final String value;
  final String label;
  final Color color;
  const _StatCard(
      {required this.emoji,
        required this.value,
        required this.label,
        required this.color});

  @override
  Widget build(BuildContext context) {
    final dark = HSLColor.fromColor(color)
        .withLightness(
        (HSLColor.fromColor(color).lightness - 0.18).clamp(0.0, 1.0))
        .toColor();

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: color.withValues(alpha: 0.20), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: dark.withValues(alpha: 0.22),
            blurRadius: 0,
            offset: const Offset(0, 3),
          ),
          BoxShadow(
            color: color.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(children: [
        Container(
          width: 42, height: 42,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
                color: color.withValues(alpha: 0.22), width: 1.2),
          ),
          child: Center(
              child: EmojiText(emoji, style: const TextStyle(fontSize: 19))),
        ),
        const SizedBox(width: 12),
        Expanded(
          child:
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: dark,
                letterSpacing: -0.5,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            EmojiText(
              label,
              style: const TextStyle(
                  fontSize: 11, color: AppTheme.textHint, fontWeight: FontWeight.w600),
            ),
          ]),
        ),
      ]),
    );
  }
}