// lib/widgets/tournament_race_overlay.dart
//
// TOURNAMENT RACE OVERLAY — Dynamic Podium/Race v6

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:guessinchat/app_theme.dart';
import 'package:guessinchat/widgets/game_art.dart';
import 'round_players.dart';

class RaceEntry {
  final String? userId;
  String get playerKey => userId ?? name;
  final String name;
  final int score;
  final bool isMe;

  const RaceEntry({
    this.userId,
    required this.name,
    required this.score,
    required this.isMe,
  });
}

class TournamentRaceOverlay extends StatefulWidget {
  final List<RaceEntry> previousRanking;
  final Map<String, RoundPlayer> players;
  final List<RaceEntry> currentRanking;
  final int roundNumber;
  final int totalRounds;
  final String myName;
  final VoidCallback onDismiss;

  const TournamentRaceOverlay({
    super.key,
    this.players = const {},
    required this.previousRanking,
    required this.currentRanking,
    required this.roundNumber,
    required this.totalRounds,
    required this.myName,
    required this.onDismiss,
  });

  @override
  State<TournamentRaceOverlay> createState() => _TournamentRaceOverlayState();
}

class _TournamentRaceOverlayState extends State<TournamentRaceOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _enterCtrl;
  late final AnimationController _raceCtrl;
  late final AnimationController _ambientCtrl;
  late final AnimationController _particleCtrl;
  late final AnimationController _exitCtrl;

  late final Map<String, int> _prevRanks;
  late final Map<String, int> _prevScores;
  late final Map<String, int> _deltaScores;
  late final bool _hasRankUp;
  late final int _maxScore;

  final math.Random _rng = math.Random();
  late final List<_RaceSpark> _sparks;

  bool _dismissed = false;

  @override
  void initState() {
    super.initState();

    _prevRanks = <String, int>{};
    _prevScores = <String, int>{};
    for (int i = 0; i < widget.previousRanking.length; i++) {
      final e = widget.previousRanking[i];
      _prevRanks[e.playerKey] = i;
      _prevScores[e.playerKey] = e.score;
    }

    _deltaScores = <String, int>{};
    bool rankUp = false;
    for (int i = 0; i < widget.currentRanking.length; i++) {
      final e = widget.currentRanking[i];
      final prevScore = _prevScores[e.playerKey] ?? 0;
      final delta = e.score - prevScore;
      if (delta > 0) _deltaScores[e.playerKey] = delta;
      final prevRank = _prevRanks[e.playerKey];
      if (prevRank != null && prevRank > i) rankUp = true;
    }
    _hasRankUp = rankUp;
    _maxScore = math.max(
      1,
      widget.currentRanking.isEmpty
          ? 1
          : widget.currentRanking.map((e) => e.score).reduce(math.max),
    );

    _sparks = List.generate(
      _hasRankUp || _deltaScores.isNotEmpty ? 74 : 34,
          (_) => _RaceSpark.make(_rng),
    );

    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _raceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1180),
    );
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);
    _particleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    _exitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _runSequence();
    });
  }

  Future<void> _runSequence() async {
    if (MediaQuery.disableAnimationsOf(context)) {
      _ambientCtrl.stop();
      _enterCtrl.value = _raceCtrl.value = 1;
      await Future.delayed(const Duration(milliseconds: 5200));
      if (mounted && !_dismissed) widget.onDismiss();
      return;
    }
    _enterCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 220));
    if (!mounted || _dismissed) return;
    _raceCtrl.forward();
    _particleCtrl.forward(from: 0);
    if (_hasRankUp || _deltaScores.isNotEmpty) HapticFeedback.mediumImpact();

    await Future.delayed(const Duration(milliseconds: 5200));
    if (!mounted || _dismissed) return;
    _dismiss();
  }

  Future<void> _dismiss() async {
    if (_dismissed) return;
    _dismissed = true;
    await _exitCtrl.forward(from: 0);
    if (!mounted) return;
    widget.onDismiss();
  }

  @override
  void dispose() {
    _enterCtrl.dispose();
    _raceCtrl.dispose();
    _ambientCtrl.dispose();
    _particleCtrl.dispose();
    _exitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final exitOpacity = 1.0 - _exitCtrl.value;
    final exitScale = 1.0 - _exitCtrl.value * 0.035;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _dismiss,
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _enterCtrl,
          _raceCtrl,
          _ambientCtrl,
          _particleCtrl,
          _exitCtrl,
        ]),
        builder: (_, _) {
          final enter = _easeOutBack(_enterCtrl.value);
          return Opacity(
            opacity: exitOpacity.clamp(0.0, 1.0),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _RaceBackdropPainter(
                      progress: _enterCtrl.value,
                      ambient: _ambientCtrl.value,
                      roundProgress: widget.roundNumber / math.max(1, widget.totalRounds),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: CustomPaint(
                    painter: _RaceSparkPainter(
                      sparks: _sparks,
                      progress: _particleCtrl.value,
                      ambient: _ambientCtrl.value,
                    ),
                  ),
                ),
                Center(
                  child: Transform.translate(
                    offset: Offset(0, 38 * (1.0 - enter)),
                    child: Transform.scale(
                      scale: (0.94 + 0.06 * enter) * exitScale,
                      child: Opacity(
                        opacity: enter.clamp(0.0, 1.0),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 640),
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: SingleChildScrollView(
                              child: _RacePanel(
                                players: widget.players,
                                previousRanks: _prevRanks,
                                deltaScores: _deltaScores,
                                currentRanking: widget.currentRanking,
                                roundNumber: widget.roundNumber,
                                totalRounds: widget.totalRounds,
                                raceProgress: _raceCtrl.value,
                                ambient: _ambientCtrl.value,
                                maxScore: _maxScore,
                                hasRankUp: _hasRankUp,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _RacePanel extends StatelessWidget {
  final Map<String, int> previousRanks;
  final Map<String, int> deltaScores;
  final Map<String, RoundPlayer> players;
  final List<RaceEntry> currentRanking;
  final int roundNumber;
  final int totalRounds;
  final double raceProgress;
  final double ambient;
  final int maxScore;
  final bool hasRankUp;

  const _RacePanel({
    required this.players,
    required this.previousRanks,
    required this.deltaScores,
    required this.currentRanking,
    required this.roundNumber,
    required this.totalRounds,
    required this.raceProgress,
    required this.ambient,
    required this.maxScore,
    required this.hasRankUp,
  });

  @override
  Widget build(BuildContext context) {
    final shown = currentRanking.take(8).toList();
    final progress = (roundNumber / math.max(1, totalRounds)).clamp(0.0, 1.0);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.surface.withValues(alpha: 0.96),
            const Color(0xFFEFFBFF),
            const Color(0xFFFFF7E7),
          ],
        ),
        border: Border.all(color: AppTheme.surface.withValues(alpha: 0.86), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F766E).withValues(alpha: 0.26),
            blurRadius: 44,
            offset: const Offset(0, 24),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 0,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _PanelShimmerPainter(ambient: ambient),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Header(
                    roundNumber: roundNumber,
                    totalRounds: totalRounds,
                    progress: progress,
                    hasRankUp: hasRankUp,
                  ),
                  const SizedBox(height: 18),
                  if (currentRanking.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 34),
                      child: Text(
                        'Belum ada skor ronde ini.',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    )
                  else
                    ...List.generate(shown.length, (i) {
                      final entry = shown[i];
                      final prevRank = previousRanks[entry.playerKey];
                      final movedUp = prevRank != null && prevRank > i;
                      final movedDown = prevRank != null && prevRank < i;
                      final delta = deltaScores[entry.playerKey] ?? 0;
                      return Padding(
                        padding: EdgeInsets.only(bottom: i == shown.length - 1 ? 0 : 10),
                        child: _RaceRow(
                          player: players[entry.userId],
                          entry: entry,
                          rank: i + 1,
                          previousRank: prevRank == null ? null : prevRank + 1,
                          movedUp: movedUp,
                          movedDown: movedDown,
                          delta: delta,
                          maxScore: maxScore,
                          progress: raceProgress,
                          ambient: ambient,
                        ),
                      );
                    }),
                  const SizedBox(height: 16),
                  Opacity(
                    opacity: 0.42 + 0.32 * math.sin(ambient * math.pi * 2),
                    child: const Text(
                      'Ketuk untuk lanjut',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final int roundNumber;
  final int totalRounds;
  final double progress;
  final bool hasRankUp;

  const _Header({
    required this.roundNumber,
    required this.totalRounds,
    required this.progress,
    required this.hasRankUp,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [AppTheme.quizGold, AppTheme.orangeLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.orangeLight.withValues(alpha: 0.32),
                    blurRadius: 18,
                    offset: const Offset(0, 9),
                  ),
                ],
              ),
              child: const Icon(Icons.flag_rounded, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasRankUp ? 'Klasemen Berguncang!' : 'Klasemen Sementara',
                    style: const TextStyle(
                      color: AppTheme.textDark,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Ronde $roundNumber dari $totalRounds',
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFECFEFF),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xFF67E8F9).withValues(alpha: 0.55)),
              ),
              child: Text(
                '${(progress * 100).round()}%',
                style: const TextStyle(
                  color: Color(0xFF0E7490),
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 10,
            decoration: BoxDecoration(
              color: AppTheme.border,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: progress,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppTheme.onlineLight, AppTheme.quizGold, AppTheme.quizGold],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RaceRow extends StatelessWidget {
  final RoundPlayer? player;
  final RaceEntry entry;
  final int rank;
  final int? previousRank;
  final bool movedUp;
  final bool movedDown;
  final int delta;
  final int maxScore;
  final double progress;
  final double ambient;

  const _RaceRow({
    required this.player,
    required this.entry,
    required this.rank,
    required this.previousRank,
    required this.movedUp,
    required this.movedDown,
    required this.delta,
    required this.maxScore,
    required this.progress,
    required this.ambient,
  });

  @override
  Widget build(BuildContext context) {
    final enter = _easeOutCubic(((progress - 0.08 * (rank - 1)) / 0.64).clamp(0.0, 1.0));
    final scoreFactor = (entry.score / math.max(1, maxScore)).clamp(0.06, 1.0);
    final rankColor = _rankColor(rank);
    final glow = entry.isMe || movedUp;
    final rankShift = previousRank == null ? 0.0 : ((previousRank! - rank).toDouble()).clamp(-3.0, 3.0);
    final y = (1.0 - enter) * (30 + rank * 2) - rankShift * 10 * (1.0 - enter);

    return Opacity(
      opacity: enter.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, y),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              colors: entry.isMe
                  ? [const Color(0xFFECFEFF), const Color(0xFFE0F2FE)]
                  : [AppTheme.surface.withValues(alpha: 0.94), AppTheme.surface.withValues(alpha: 0.74)],
            ),
            border: Border.all(
              color: entry.isMe
                  ? AppTheme.primary.withValues(alpha: 0.45)
                  : rankColor.withValues(alpha: rank <= 3 ? 0.35 : 0.16),
              width: entry.isMe ? 1.8 : 1.1,
            ),
            boxShadow: [
              if (glow)
                BoxShadow(
                  color: (entry.isMe ? AppTheme.primary : rankColor).withValues(alpha: 0.22 + 0.08 * ambient),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
            ],
          ),
          child: Row(
            children: [
              _RankBadge(rank: rank, color: rankColor),
              if (player != null) ...[
                const SizedBox(width: 6),
                RoundPortrait(player!, size: 36),
              ],
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.isMe ? '${entry.name}  •  Kamu' : entry.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppTheme.textDark,
                              fontSize: 14.5,
                              fontWeight: entry.isMe ? FontWeight.w900 : FontWeight.w800,
                            ),
                          ),
                        ),
                        if (MediaQuery.sizeOf(context).width >= 390) ...[
                          if (movedUp)
                            _MovePill(label: '↑ ${previousRank! - rank}', color: AppTheme.success)
                          else if (movedDown)
                            _MovePill(label: '↓ ${rank - previousRank!}', color: AppTheme.error)
                          else if (delta > 0)
                            const _MovePill(label: '+', color: AppTheme.sky),
                        ],
                      ],
                    ),
                    const SizedBox(height: 7),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppTheme.border,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: (scoreFactor * enter).clamp(0.0, 1.0),
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: rank <= 3
                                      ? [rankColor, AppTheme.quizGold]
                                      : [AppTheme.primary, AppTheme.quizGold],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${entry.score}',
                    style: const TextStyle(
                      color: AppTheme.textDark,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                  if (delta > 0)
                    Text(
                      '+$delta',
                      style: const TextStyle(
                        color: AppTheme.success,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                      ),
                    )
                  else
                    const Text(
                      'poin',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Color _rankColor(int rank) {
    switch (rank) {
      case 1:
        return const Color(0xFFFFB020);
      case 2:
        return AppTheme.textMuted;
      case 3:
        return const Color(0xFFB45309);
      default:
        return AppTheme.primary;
    }
  }
}

class _RankBadge extends StatelessWidget {
  final int rank;
  final Color color;

  const _RankBadge({required this.rank, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [color, Color.lerp(color, Colors.black, 0.18)!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.28),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Center(
        child: Text(
          '$rank',
          style: TextStyle(
            color: AppTheme.surface,
            fontSize: rank <= 3 ? 20 : 15,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _MovePill extends StatelessWidget {
  final String label;
  final Color color;

  const _MovePill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.26)),
      ),
      child: EmojiText(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _RaceBackdropPainter extends CustomPainter {
  final double progress;
  final double ambient;
  final double roundProgress;

  _RaceBackdropPainter({
    required this.progress,
    required this.ambient,
    required this.roundProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final fade = progress.clamp(0.0, 1.0);
    canvas.drawRect(rect, Paint()..color = const Color(0xFF03151C).withValues(alpha: 0.88 * fade));

    final dx = math.sin(ambient * math.pi * 2) * 0.34;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(-1 + dx, -1),
          end: Alignment(1, 1),
          colors: [
            AppTheme.onlineLight.withValues(alpha: 0.30 * fade),
            AppTheme.quizGold.withValues(alpha: 0.18 * fade),
            AppTheme.quizGold.withValues(alpha: 0.12 * fade),
            Colors.transparent,
          ],
        ).createShader(rect),
    );

    final center = size.center(Offset.zero);
    for (int i = 0; i < 5; i++) {
      final t = ((ambient + i * 0.18) % 1.0);
      final r = size.shortestSide * (0.12 + t * (0.65 + roundProgress * 0.3));
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = AppTheme.surface.withValues(alpha: 0.075 * fade * (1 - t)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RaceBackdropPainter oldDelegate) => true;
}

class _RaceSparkPainter extends CustomPainter {
  final List<_RaceSpark> sparks;
  final double progress;
  final double ambient;

  _RaceSparkPainter({
    required this.sparks,
    required this.progress,
    required this.ambient,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final p = _easeOutCubic(progress);
    final fade = (1.0 - progress).clamp(0.0, 1.0);

    for (final s in sparks) {
      final pos = center + Offset(math.cos(s.angle), math.sin(s.angle)) * s.speed * p * size.shortestSide * 0.55 + Offset(0, progress * progress * s.gravity * 80);
      canvas.drawCircle(
        pos,
        s.size * (0.9 + 0.5 * math.sin(progress * math.pi)),
        Paint()
          ..color = s.color.withValues(alpha: s.alpha * fade)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.4),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RaceSparkPainter oldDelegate) => true;
}

class _PanelShimmerPainter extends CustomPainter {
  final double ambient;

  _PanelShimmerPainter({required this.ambient});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final x = -size.width + ambient * size.width * 2;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.transparent,
            AppTheme.surface.withValues(alpha: 0.22),
            Colors.transparent,
          ],
          stops: const [0.38, 0.50, 0.62],
          transform: _GradientSlideTransform(x),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _PanelShimmerPainter oldDelegate) => ambient != oldDelegate.ambient;
}

class _GradientSlideTransform extends GradientTransform {
  final double dx;

  const _GradientSlideTransform(this.dx);

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(dx, 0, 0);
  }
}

class _RaceSpark {
  final double angle;
  final double speed;
  final double size;
  final double alpha;
  final double gravity;
  final Color color;

  const _RaceSpark({
    required this.angle,
    required this.speed,
    required this.size,
    required this.alpha,
    required this.gravity,
    required this.color,
  });

  factory _RaceSpark.make(math.Random rng) {
    const palette = [
      AppTheme.onlineLight,
      AppTheme.quizGold,
      AppTheme.quizGold,
      AppTheme.error,
      AppTheme.surface,
    ];
    return _RaceSpark(
      angle: rng.nextDouble() * math.pi * 2,
      speed: 0.24 + rng.nextDouble() * 1.05,
      size: 1.6 + rng.nextDouble() * 5.2,
      alpha: 0.32 + rng.nextDouble() * 0.62,
      gravity: 0.1 + rng.nextDouble() * 0.55,
      color: palette[rng.nextInt(palette.length)],
    );
  }
}

double _easeOutCubic(double t) {
  final v = t.clamp(0.0, 1.0);
  return 1.0 - math.pow(1.0 - v, 3).toDouble();
}

double _easeOutBack(double t) {
  final v = t.clamp(0.0, 1.0) - 1.0;
  const c1 = 1.70158;
  const c3 = c1 + 1.0;
  return 1.0 + c3 * v * v * v + c1 * v * v;
}
