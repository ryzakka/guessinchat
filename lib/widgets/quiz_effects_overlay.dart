// lib/widgets/quiz_effects_overlay.dart
//
// QUIZ EFFECTS OVERLAY — Cinematic v6
// Fokus: jawaban benar/salah terasa lebih megah, dinamis, dan tetap ringan.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_theme.dart';
import '../theme/arcade.dart';
import 'game_art.dart';
import 'galaxy_crew.dart';

class QuizEffectEvent {
  final bool isCorrect;
  final int points;
  final int streak;
  final String diffKey;
  final String? streakLabel;

  CrewMood get mood => !isCorrect ? CrewMood.wrong
      : streak >= 3 ? CrewMood.streak : CrewMood.correct;

  final int _uid;
  static int _seq = 0;

  QuizEffectEvent({
    required this.isCorrect,
    required this.points,
    required this.streak,
    required this.diffKey,
    this.streakLabel,
  }) : _uid = _seq++;

  @override
  bool operator ==(Object other) => other is QuizEffectEvent && other._uid == _uid;

  @override
  int get hashCode => _uid;
}

class QuizEffectsOverlay extends StatefulWidget {
  final QuizEffectEvent? event;

  final String? avatar;
  const QuizEffectsOverlay({super.key, this.event, this.avatar});

  @override
  State<QuizEffectsOverlay> createState() => _QuizEffectsOverlayState();
}

class _QuizEffectsOverlayState extends State<QuizEffectsOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _flashCtrl;
  late final AnimationController _burstCtrl;
  late final AnimationController _cardCtrl;
  late final AnimationController _confettiCtrl;
  late final AnimationController _streakCtrl;
  late final AnimationController _tokenCtrl;
  late final AnimationController _ambientCtrl;

  final math.Random _rng = math.Random();
  final List<_Particle> _particles = [];
  final List<_ConfettiShard> _confetti = [];
  final List<_ScoreToken> _tokens = [];

  QuizEffectEvent? _event;
  bool _showCard = false;
  bool _showStreak = false;
  bool _showToken = false;
  int _runId = 0;

  bool get _isActive =>
      _event != null ||
          _flashCtrl.isAnimating ||
          _burstCtrl.isAnimating ||
          _cardCtrl.isAnimating ||
          _confettiCtrl.isAnimating ||
          _streakCtrl.isAnimating ||
          _tokenCtrl.isAnimating;

  @override
  void initState() {
    super.initState();

    _flashCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _burstCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1550),
    );
    _cardCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2250),
    );
    _confettiCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    );
    _streakCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2850),
    );
    _tokenCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    );
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    if (widget.event != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.event != null) _trigger(widget.event!);
      });
    }
  }

  @override
  void didUpdateWidget(covariant QuizEffectsOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.event == oldWidget.event) return;
    _event = null;
    for (final controller in [
      _ambientCtrl, _flashCtrl, _burstCtrl, _cardCtrl,
      _confettiCtrl, _streakCtrl, _tokenCtrl,
    ]) {
      controller.stop();
    }
    if (widget.event == null) {
      _runId++; // Invalidate callbacks when the next round clears the result.
    } else {
      _trigger(widget.event!);
    }
  }

  void _trigger(QuizEffectEvent event) {
    final run = ++_runId;

    _event = event;
    _showCard = true;
    _showStreak = false;
    _showToken = false;
    if (MediaQuery.disableAnimationsOf(context)) {
      _ambientCtrl.stop();
      setState(() {});
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (!mounted || run != _runId) return;
        setState(() => _event = null);
      });
      return;
    }
    _ambientCtrl.repeat(reverse: true);
    _particles
      ..clear()
      ..addAll(List.generate(
        event.isCorrect ? 128 : 72,
            (_) => _Particle.make(_rng, event.isCorrect),
      ));
    _confetti
      ..clear()
      ..addAll(List.generate(
        event.isCorrect ? 90 : 24,
            (_) => _ConfettiShard.make(_rng, event.isCorrect),
      ));
    _tokens
      ..clear()
      ..addAll(_makeTokens(event));

    if (mounted) setState(() {});

    if (event.isCorrect) {
      HapticFeedback.heavyImpact();
      Future.delayed(const Duration(milliseconds: 95), () {
        if (!mounted || run != _runId) return;
        HapticFeedback.mediumImpact();
      });
    } else {
      HapticFeedback.vibrate();
    }

    _flashCtrl.forward(from: 0);
    _burstCtrl.forward(from: 0);
    _cardCtrl.forward(from: 0);

    if (event.isCorrect) {
      Future.delayed(const Duration(milliseconds: 180), () {
        if (!mounted || run != _runId) return;
        _showToken = true;
        setState(() {});
        _tokenCtrl.forward(from: 0);
      });
      Future.delayed(const Duration(milliseconds: 340), () {
        if (!mounted || run != _runId) return;
        _confettiCtrl.forward(from: 0);
      });
      if (event.streak >= 3) {
        Future.delayed(const Duration(milliseconds: 1450), () {
          if (!mounted || run != _runId) return;
          _showStreak = true;
          setState(() {});
          _streakCtrl.forward(from: 0);
        });
      }
    }

    Future.delayed(const Duration(milliseconds: 4700), () {
      if (!mounted || run != _runId) return;
      _ambientCtrl.stop();
      setState(() {
        _event = null;
        _showCard = false;
        _showStreak = false;
        _showToken = false;
        _particles.clear();
        _confetti.clear();
        _tokens.clear();
      });
    });
  }

  List<_ScoreToken> _makeTokens(QuizEffectEvent event) {
    if (!event.isCorrect || event.points <= 0) return const [];
    final base = <_ScoreToken>[
      _ScoreToken(
        text: '+${event.points}',
        icon: '✦',
        dx: 0,
        dy: 0,
        scale: 1.0,
      ),
    ];
    if (event.streak >= 3) {
      base.add(_ScoreToken(
        text: 'x${event.streak}',
        icon: '🔥',
        dx: -82,
        dy: 30,
        scale: 0.78,
      ));
    }
    if (event.diffKey.toLowerCase().contains('sulit')) {
      base.add(const _ScoreToken(
        text: 'BONUS',
        icon: '💎',
        dx: 92,
        dy: 26,
        scale: 0.72,
      ));
    }
    return base;
  }

  @override
  void dispose() {
    _flashCtrl.dispose();
    _burstCtrl.dispose();
    _cardCtrl.dispose();
    _confettiCtrl.dispose();
    _streakCtrl.dispose();
    _tokenCtrl.dispose();
    _ambientCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isActive) return const SizedBox.shrink();

    final event = _event;
    if (event == null) return const SizedBox.shrink();
    final crew = Crew.find(widget.avatar ?? "");
    if (MediaQuery.disableAnimationsOf(context)) {
      return IgnorePointer(
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: Semantics(
              liveRegion: true,
              child: Chip(
                avatar: crew != null
                    ? PlayerPortrait(crew.id, size: 24, mood: event.mood)
                    : Icon(event.isCorrect ? Icons.star_rounded : Icons.info_outline),
                label: Text(
                  event.isCorrect
                      ? 'Benar! +${event.points} poin'
                      : 'Belum tepat',
                ),
              ),
            ),
          ),
        ),
      );
    }

    return IgnorePointer(
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: Listenable.merge([_flashCtrl, _ambientCtrl]),
              builder: (_, _) => CustomPaint(
                painter: _FlashAndAuroraPainter(
                  progress: _flashCtrl.value,
                  ambient: _ambientCtrl.value,
                  isCorrect: event.isCorrect,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _burstCtrl,
              builder: (_, _) => CustomPaint(
                painter: _ParticleBurstPainter(
                  particles: _particles,
                  progress: _burstCtrl.value,
                  isCorrect: event.isCorrect,
                ),
              ),
            ),
          ),
          if (event.isCorrect)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _confettiCtrl,
                builder: (_, _) => CustomPaint(
                  painter: _ConfettiRainPainter(
                    shards: _confetti,
                    progress: _confettiCtrl.value,
                  ),
                ),
              ),
            ),
          if (_showToken)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _tokenCtrl,
                builder: (_, _) => _ScoreTokenLayer(
                  tokens: _tokens,
                  progress: _tokenCtrl.value,
                  isCorrect: event.isCorrect,
                ),
              ),
            ),
          if (_showCard)
            Center(
              child: AnimatedBuilder(
                animation: _cardCtrl,
                builder: (_, _) => FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _CinematicResultCard(
                    key: ValueKey(event),
                    crew: crew,
                    event: event,
                    progress: _cardCtrl.value,
                    ambient: _ambientCtrl.value,
                  ),
                ),
              ),
            ),
          if (_showStreak)
            Positioned(
              top: 24,
              left: 16,
              right: 16,
              child: AnimatedBuilder(
                animation: Listenable.merge([_streakCtrl, _ambientCtrl]),
                builder: (_, _) => _StreakBanner(
                  key: ValueKey(event),
                  crew: crew,
                  event: event,
                  progress: _streakCtrl.value,
                  ambient: _ambientCtrl.value,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CinematicResultCard extends StatelessWidget {
  final QuizEffectEvent event;
  final double progress;
  final double ambient;

  final Crew? crew;
  const _CinematicResultCard({
    super.key,
    required this.crew,
    required this.event,
    required this.progress,
    required this.ambient,
  });

  @override
  Widget build(BuildContext context) {
    final correct = event.isCorrect;
    final enter = _easeOutBack((progress / 0.28).clamp(0.0, 1.0));
    final hold = progress < 0.68 ? 1.0 : 1.0 - ((progress - 0.68) / 0.32).clamp(0.0, 1.0);
    final fadeIn = (progress / 0.12).clamp(0.0, 1.0);
    final opacity = (fadeIn * hold).clamp(0.0, 1.0);
    final scale = correct
        ? 0.78 + 0.30 * enter - 0.12 * (1.0 - hold)
        : 0.92 + 0.12 * enter - 0.10 * (1.0 - hold);
    final y = (1.0 - enter) * 36 - (1.0 - hold) * 28;
    final shake = correct ? 0.0 : math.sin(progress * math.pi * 18) * (1.0 - progress).clamp(0.0, 1.0) * 14;

    final primary = correct ? Arcade.mint : Arcade.coral;
    final secondary = correct ? AppTheme.quizGold : AppTheme.warningAmber;
    final dark = correct ? AppTheme.successMid : AppTheme.errorDark;

    return Opacity(
      opacity: opacity,
      child: Transform.translate(
        offset: Offset(shake, y),
        child: Transform.scale(
          scale: scale,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 300 + ambient * 10,
                height: 300 + ambient * 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      primary.withValues(alpha: 0.26),
                      secondary.withValues(alpha: 0.12),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              Container(
                width: 250,
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      correct ? const Color(0xff215570) : const Color(0xff712e62),
                      Arcade.plum,
                      Arcade.deep,
                    ],
                  ),
                  border: Border.all(color: primary, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: primary.withValues(alpha: 0.42),
                      blurRadius: 36,
                      spreadRadius: 2,
                      offset: const Offset(0, 18),
                    ),
                    BoxShadow(
                      color: dark.withValues(alpha: 0.18),
                      blurRadius: 0,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (crew != null)
                      PlayerPortrait(crew!.id, size: 104, mood: event.mood)
                    else FoxArt(correct ? FoxPose.cheering : FoxPose.panic, size: 78),
                    const SizedBox(height: 12),
                    Text(
                      correct ? 'BENAR!' : 'BELUM TEPAT',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: correct ? 28 : 24,
                        letterSpacing: 0.8,
                        fontWeight: FontWeight.w900,
                        color: primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      correct
                          ? '+${event.points} poin  •  ${_difficultyLabel(event.diffKey)}'
                          : 'Tenang, ronde berikutnya masih terbuka.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                        color: Arcade.ice,
                      ),
                    ),
                    if (correct && event.streak >= 2) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.warningLight,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: const Color(0xFFF5B73B).withValues(alpha: 0.45)),
                        ),
                        child: Text(
                          '🔥 Streak ${event.streak}x',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.warningBrown,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _difficultyLabel(String key) {
    switch (key.toLowerCase()) {
      case 'sulit':
        return 'Sulit';
      case 'sedang':
        return 'Sedang';
      default:
        return 'Mudah';
    }
  }
}

class _ScoreTokenLayer extends StatelessWidget {
  final List<_ScoreToken> tokens;
  final double progress;
  final bool isCorrect;

  const _ScoreTokenLayer({
    required this.tokens,
    required this.progress,
    required this.isCorrect,
  });

  @override
  Widget build(BuildContext context) {
    final enter = _easeOutBack((progress / 0.32).clamp(0.0, 1.0));
    final fade = progress < 0.72 ? 1.0 : 1.0 - ((progress - 0.72) / 0.28).clamp(0.0, 1.0);
    final rise = _easeOutCubic(progress) * 96;
    return Center(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final token in tokens)
            Transform.translate(
              offset: Offset(token.dx, token.dy - rise),
              child: Opacity(
                opacity: fade,
                child: Transform.scale(
                  scale: token.scale * (0.65 + 0.45 * enter),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        colors: isCorrect
                            ? [AppTheme.onlineLight, AppTheme.quizGold]
                            : [AppTheme.error, AppTheme.warningAmber],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (isCorrect ? AppTheme.onlineLight : AppTheme.error)
                              .withValues(alpha: 0.36),
                          blurRadius: 22,
                          offset: const Offset(0, 9),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        EmojiText(token.icon, style: const TextStyle(fontSize: 15)),
                        const SizedBox(width: 6),
                        Text(
                          token.text,
                          style: const TextStyle(
                            color: AppTheme.surface,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StreakBanner extends StatelessWidget {
  final QuizEffectEvent event;
  final double progress;
  final double ambient;

  final Crew? crew;
  const _StreakBanner({
    super.key,
    required this.crew,
    required this.event,
    required this.progress,
    required this.ambient,
  });

  @override
  Widget build(BuildContext context) {
    final enter = _easeOutBack((progress / 0.22).clamp(0.0, 1.0));
    final exit = progress < 0.82 ? 1.0 : 1.0 - ((progress - 0.82) / 0.18).clamp(0.0, 1.0);
    final opacity = enter.clamp(0.0, 1.0) * exit;
    final y = -64 + 64 * enter - (1.0 - exit) * 24;

    final label = event.streakLabel?.trim().isNotEmpty == true
        ? event.streakLabel!.trim()
        : 'Streak ${event.streak}x menyala!';

    return Opacity(
      opacity: opacity,
      child: Transform.translate(
        offset: Offset(0, y),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 430),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                colors: [
                  AppTheme.quizGold,
                  AppTheme.error,
                  Color.lerp(AppTheme.primaryLight, AppTheme.quizGold, ambient)!,
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.error.withValues(alpha: 0.36),
                  blurRadius: 30,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (crew != null)
                  PlayerPortrait(crew!.id, size: 44, mood: CrewMood.streak)
                else ...[
                  const FoxArt(FoxPose.flying, size: 40),
                  const GameArt(GameAssets.combo, width: 74, height: 28),
                ],
                const SizedBox(width: 10),
                Flexible(
                  child: EmojiText(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppTheme.surface,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${event.streak}x',
                  style: const TextStyle(
                    color: AppTheme.surface,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FlashAndAuroraPainter extends CustomPainter {
  final double progress;
  final double ambient;
  final bool isCorrect;

  _FlashAndAuroraPainter({
    required this.progress,
    required this.ambient,
    required this.isCorrect,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final main = isCorrect ? AppTheme.onlineLight : AppTheme.error;
    final second = isCorrect ? AppTheme.quizGold : AppTheme.warningAmber;

    final flash = progress < 0.4
        ? math.sin(progress / 0.4 * math.pi).clamp(0.0, 1.0)
        : (1.0 - ((progress - 0.4) / 0.6).clamp(0.0, 1.0)) * 0.32;

    if (flash > 0) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            center: Alignment.center,
            radius: 1.25,
            colors: [
              main.withValues(alpha: 0.30 * flash),
              second.withValues(alpha: 0.16 * flash),
              Colors.transparent,
            ],
          ).createShader(rect),
      );
    }

    final vignette = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.transparent,
          Colors.black.withValues(alpha: 0.20 * flash),
        ],
        stops: const [0.52, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, vignette);

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = main.withValues(alpha: 0.22 * (1.0 - progress).clamp(0.0, 1.0));

    final center = size.center(Offset.zero);
    for (int i = 0; i < 3; i++) {
      final t = ((progress + i * 0.18) % 1.0).clamp(0.0, 1.0);
      final r = (60 + t * size.shortestSide * 0.68) * (0.94 + ambient * 0.08);
      canvas.drawCircle(center, r, ringPaint..color = main.withValues(alpha: 0.18 * (1.0 - t)));
    }
  }

  @override
  bool shouldRepaint(covariant _FlashAndAuroraPainter oldDelegate) =>
      progress != oldDelegate.progress ||
          ambient != oldDelegate.ambient ||
          isCorrect != oldDelegate.isCorrect;
}

class _ParticleBurstPainter extends CustomPainter {
  final List<_Particle> particles;
  final double progress;
  final bool isCorrect;

  _ParticleBurstPainter({
    required this.particles,
    required this.progress,
    required this.isCorrect,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final t = _easeOutCubic(progress);
    final fade = (1.0 - progress).clamp(0.0, 1.0);

    final rayPaint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6;

    for (int i = 0; i < 18; i++) {
      final angle = (math.pi * 2 / 18) * i + progress * 0.8;
      final len = size.shortestSide * (0.20 + 0.28 * t);
      final p1 = center + Offset(math.cos(angle), math.sin(angle)) * (24 + 28 * t);
      final p2 = center + Offset(math.cos(angle), math.sin(angle)) * len;
      rayPaint.color = (isCorrect ? AppTheme.successLight : AppTheme.errorLight)
          .withValues(alpha: 0.18 * fade);
      canvas.drawLine(p1, p2, rayPaint);
    }

    for (final p in particles) {
      final distance = p.speed * t * size.shortestSide * 0.50;
      final gravity = Offset(0, progress * progress * p.gravity * 92);
      final pos = center + Offset(math.cos(p.angle), math.sin(p.angle)) * distance + gravity;
      final alpha = fade * p.alpha;
      final radius = p.size * (0.75 + 0.6 * math.sin(progress * math.pi));

      final paint = Paint()
        ..color = p.color.withValues(alpha: alpha)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, p.blur);
      canvas.drawCircle(pos, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticleBurstPainter oldDelegate) =>
      progress != oldDelegate.progress || particles != oldDelegate.particles;
}

class _ConfettiRainPainter extends CustomPainter {
  final List<_ConfettiShard> shards;
  final double progress;

  _ConfettiRainPainter({required this.shards, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    for (final s in shards) {
      final y = ((s.y + progress * s.speed) % 1.25) * size.height - size.height * 0.18;
      final x = (s.x + math.sin(progress * math.pi * 2 + s.phase) * 0.035) * size.width;
      final angle = progress * s.spin + s.phase;
      final fade = progress < 0.82 ? 1.0 : 1.0 - ((progress - 0.82) / 0.18).clamp(0.0, 1.0);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: s.w,
        height: s.h,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(2)),
        Paint()..color = s.color.withValues(alpha: 0.84 * fade),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiRainPainter oldDelegate) =>
      progress != oldDelegate.progress || shards != oldDelegate.shards;
}

class _Particle {
  final double angle;
  final double speed;
  final double size;
  final double gravity;
  final double alpha;
  final double blur;
  final Color color;

  const _Particle({
    required this.angle,
    required this.speed,
    required this.size,
    required this.gravity,
    required this.alpha,
    required this.blur,
    required this.color,
  });

  factory _Particle.make(math.Random rng, bool correct) {
    final palette = correct ? _correctPalette : _wrongPalette;
    return _Particle(
      angle: rng.nextDouble() * math.pi * 2,
      speed: 0.34 + rng.nextDouble() * 1.25,
      size: 2.0 + rng.nextDouble() * 7.0,
      gravity: correct ? 0.15 + rng.nextDouble() * 0.65 : 0.05 + rng.nextDouble() * 0.45,
      alpha: 0.48 + rng.nextDouble() * 0.52,
      blur: rng.nextDouble() < 0.35 ? 5.0 : 0.0,
      color: palette[rng.nextInt(palette.length)],
    );
  }
}

class _ConfettiShard {
  final double x;
  final double y;
  final double speed;
  final double spin;
  final double phase;
  final double w;
  final double h;
  final Color color;

  const _ConfettiShard({
    required this.x,
    required this.y,
    required this.speed,
    required this.spin,
    required this.phase,
    required this.w,
    required this.h,
    required this.color,
  });

  factory _ConfettiShard.make(math.Random rng, bool correct) {
    final palette = correct ? _confettiPalette : _wrongPalette;
    return _ConfettiShard(
      x: rng.nextDouble(),
      y: -rng.nextDouble(),
      speed: 0.52 + rng.nextDouble() * 1.15,
      spin: 6 + rng.nextDouble() * 12,
      phase: rng.nextDouble() * math.pi * 2,
      w: 5 + rng.nextDouble() * 9,
      h: 2.5 + rng.nextDouble() * 6,
      color: palette[rng.nextInt(palette.length)],
    );
  }
}

class _ScoreToken {
  final String text;
  final String icon;
  final double dx;
  final double dy;
  final double scale;

  const _ScoreToken({
    required this.text,
    required this.icon,
    required this.dx,
    required this.dy,
    required this.scale,
  });
}

const _correctPalette = [
  AppTheme.onlineLight,
  AppTheme.quizGold,
  Color(0xFFFFF176),
  AppTheme.surface,
];

const _wrongPalette = [
  AppTheme.error,
  AppTheme.orangeLight,
  AppTheme.quizGold,
  AppTheme.surface,
];

const _confettiPalette = [
  AppTheme.onlineLight,
  AppTheme.quizGold,
  AppTheme.quizGold,
  AppTheme.error,
  AppTheme.quizGoldDeep,
  AppTheme.surface,
];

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
