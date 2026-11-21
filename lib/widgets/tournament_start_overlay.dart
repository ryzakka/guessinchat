// lib/widgets/tournament_start_overlay.dart
//
// TOURNAMENT START OVERLAY — Grand Cinematic v6

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_theme.dart';

class TournamentStartOverlay extends StatefulWidget {
  final int totalQuestions;
  final String categoryLabel;
  final String difficultyLabel;
  final String difficultyKey;
  final VoidCallback onDismiss;

  const TournamentStartOverlay({
    super.key,
    required this.totalQuestions,
    required this.categoryLabel,
    required this.difficultyLabel,
    required this.difficultyKey,
    required this.onDismiss,
  });

  @override
  State<TournamentStartOverlay> createState() => _TournamentStartOverlayState();
}

class _TournamentStartOverlayState extends State<TournamentStartOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _backdropCtrl;
  late final AnimationController _heroCtrl;
  late final AnimationController _infoCtrl;
  late final AnimationController _countCtrl;
  late final AnimationController _bgCtrl;
  late final AnimationController _confettiCtrl;
  late final AnimationController _exitCtrl;

  final math.Random _rng = math.Random();
  late final List<_StartSpark> _sparks;
  late final List<_StartConfetti> _confetti;

  int _countValue = 3;
  bool _showGo = false;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();

    _backdropCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    );
    _heroCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    );
    _infoCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 760),
    );
    _countCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    );
    _bgCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
    _confettiCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    );
    _exitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );

    _sparks = List.generate(96, (_) => _StartSpark.make(_rng));
    _confetti = List.generate(72, (_) => _StartConfetti.make(_rng));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _runSequence();
    });
  }

  Future<void> _runSequence() async {
    _backdropCtrl.forward();
    _confettiCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 120));
    if (!mounted || _dismissed) return;

    _heroCtrl.forward();
    HapticFeedback.heavyImpact();
    await Future.delayed(const Duration(milliseconds: 540));
    if (!mounted || _dismissed) return;

    _infoCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 620));
    if (!mounted || _dismissed) return;

    for (final n in const [3, 2, 1]) {
      await _showCount(n);
      if (!mounted || _dismissed) return;
    }

    setState(() {
      _showGo = true;
      _countValue = 0;
    });
    HapticFeedback.heavyImpact();
    Future.delayed(const Duration(milliseconds: 80), () {
      if (mounted && !_dismissed) HapticFeedback.mediumImpact();
    });
    _countCtrl.forward(from: 0);

    await Future.delayed(const Duration(milliseconds: 760));
    if (!mounted || _dismissed) return;
    _dismiss();
  }

  Future<void> _showCount(int value) async {
    if (!mounted || _dismissed) return;
    setState(() {
      _showGo = false;
      _countValue = value;
    });
    HapticFeedback.mediumImpact();
    await _countCtrl.forward(from: 0);
    await Future.delayed(const Duration(milliseconds: 165));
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
    _backdropCtrl.dispose();
    _heroCtrl.dispose();
    _infoCtrl.dispose();
    _countCtrl.dispose();
    _bgCtrl.dispose();
    _confettiCtrl.dispose();
    _exitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final diffColor = _difficultyColor(widget.difficultyKey);
    final exitOpacity = 1.0 - _exitCtrl.value;
    final exitScale = 1.0 + _exitCtrl.value * 0.05;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _dismiss,
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _backdropCtrl,
          _heroCtrl,
          _infoCtrl,
          _countCtrl,
          _bgCtrl,
          _confettiCtrl,
          _exitCtrl,
        ]),
        builder: (_, __) {
          return Opacity(
            opacity: exitOpacity.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: exitScale,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _StartBackdropPainter(
                        progress: _backdropCtrl.value,
                        ambient: _bgCtrl.value,
                        accent: diffColor,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _StartSparkPainter(
                        sparks: _sparks,
                        progress: _heroCtrl.value,
                        ambient: _bgCtrl.value,
                        accent: diffColor,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _StartConfettiPainter(
                        shards: _confetti,
                        progress: _confettiCtrl.value,
                      ),
                    ),
                  ),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 620),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _HeroEmblem(
                              progress: _heroCtrl.value,
                              ambient: _bgCtrl.value,
                              accent: diffColor,
                            ),
                            const SizedBox(height: 22),
                            _TitleBlock(
                              progress: _heroCtrl.value,
                              ambient: _bgCtrl.value,
                            ),
                            const SizedBox(height: 18),
                            _InfoChips(
                              progress: _infoCtrl.value,
                              totalQuestions: widget.totalQuestions,
                              categoryLabel: widget.categoryLabel,
                              difficultyLabel: widget.difficultyLabel,
                              accent: diffColor,
                            ),
                            const SizedBox(height: 38),
                            _CountdownSeal(
                              progress: _countCtrl.value,
                              value: _countValue,
                              showGo: _showGo,
                              accent: diffColor,
                            ),
                            const SizedBox(height: 26),
                            Opacity(
                              opacity: (0.35 + 0.35 * math.sin(_bgCtrl.value * math.pi * 2)).clamp(0.18, 0.75),
                              child: const Text(
                                'Ketuk untuk melewati intro',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static Color _difficultyColor(String key) {
    switch (key.toLowerCase()) {
      case 'sulit':
        return const Color(0xFFFF4A6A);
      case 'sedang':
        return const Color(0xFFFFB547);
      default:
        return AppTheme.primary;
    }
  }
}

class _HeroEmblem extends StatelessWidget {
  final double progress;
  final double ambient;
  final Color accent;

  const _HeroEmblem({
    required this.progress,
    required this.ambient,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final enter = _easeOutBack((progress / 0.52).clamp(0.0, 1.0));
    final rotate = (1.0 - enter) * -0.22;
    final glow = 0.75 + 0.25 * math.sin(ambient * math.pi * 2);

    return Transform.translate(
      offset: Offset(0, -48 + 48 * enter),
      child: Transform.scale(
        scale: 0.55 + 0.55 * enter,
        child: Transform.rotate(
          angle: rotate,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 164 + 18 * glow,
                height: 164 + 18 * glow,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      accent.withValues(alpha: 0.48),
                      const Color(0xFF9B5CFF).withValues(alpha: 0.22),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              Container(
                width: 124,
                height: 124,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.96),
                      accent.withValues(alpha: 0.28),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.72),
                    width: 2.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.52),
                      blurRadius: 42,
                      offset: const Offset(0, 20),
                    ),
                  ],
                ),
                child: const Center(
                  child: Text('🏆', style: TextStyle(fontSize: 62)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TitleBlock extends StatelessWidget {
  final double progress;
  final double ambient;

  const _TitleBlock({required this.progress, required this.ambient});

  @override
  Widget build(BuildContext context) {
    final enter = _easeOutCubic(((progress - 0.20) / 0.42).clamp(0.0, 1.0));
    return Opacity(
      opacity: enter,
      child: Transform.translate(
        offset: Offset(0, 28 * (1.0 - enter)),
        child: Transform.scale(
          scale: 0.92 + 0.08 * enter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ShaderMask(
                shaderCallback: (rect) => LinearGradient(
                  colors: [
                    Colors.white,
                    const Color(0xFFFFE08A),
                    Color.lerp(const Color(0xFF7DD3FC), const Color(0xFFFFFFFF), ambient)!,
                  ],
                ).createShader(rect),
                child: const Text(
                  'TURNAMEN DIMULAI',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                    height: 1.02,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Semua pemain masuk arena. Jangan berkedip.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.76),
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoChips extends StatelessWidget {
  final double progress;
  final int totalQuestions;
  final String categoryLabel;
  final String difficultyLabel;
  final Color accent;

  const _InfoChips({
    required this.progress,
    required this.totalQuestions,
    required this.categoryLabel,
    required this.difficultyLabel,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final enter = _easeOutBack(progress.clamp(0.0, 1.0));
    return Opacity(
      opacity: enter.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, 26 * (1.0 - enter)),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            _Chip(icon: '🎯', label: '$totalQuestions soal', accent: accent),
            _Chip(icon: '🧭', label: categoryLabel, accent: const Color(0xFF55D7FF)),
            _Chip(icon: '⚡', label: difficultyLabel, accent: accent),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String icon;
  final String label;
  final Color accent;

  const _Chip({required this.icon, required this.label, required this.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(icon, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 7),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _CountdownSeal extends StatelessWidget {
  final double progress;
  final int value;
  final bool showGo;
  final Color accent;

  const _CountdownSeal({
    required this.progress,
    required this.value,
    required this.showGo,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final enter = _easeOutBack((progress / 0.46).clamp(0.0, 1.0));
    final fade = progress < 0.72 ? 1.0 : 1.0 - ((progress - 0.72) / 0.28).clamp(0.0, 1.0);
    final scale = showGo
        ? 0.72 + 0.52 * enter
        : 0.70 + 0.42 * enter - 0.08 * (1.0 - fade);
    final text = showGo ? 'GO!' : '$value';

    return Opacity(
      opacity: fade.clamp(0.0, 1.0),
      child: Transform.scale(
        scale: scale,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: showGo ? 188 : 148,
              height: showGo ? 188 : 148,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    accent.withValues(alpha: 0.48),
                    accent.withValues(alpha: 0.16),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            Container(
              width: showGo ? 128 : 108,
              height: showGo ? 128 : 108,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Colors.white, accent.withValues(alpha: 0.28)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.48),
                    blurRadius: 34,
                    offset: const Offset(0, 15),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  text,
                  style: TextStyle(
                    color: showGo ? const Color(0xFF063D36) : const Color(0xFF1F2937),
                    fontSize: showGo ? 38 : 56,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: showGo ? 1.8 : 0,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StartBackdropPainter extends CustomPainter {
  final double progress;
  final double ambient;
  final Color accent;

  _StartBackdropPainter({
    required this.progress,
    required this.ambient,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final fade = progress.clamp(0.0, 1.0);
    canvas.drawRect(rect, Paint()..color = const Color(0xFF061B24).withValues(alpha: 0.92 * fade));

    final dx = math.sin(ambient * math.pi * 2) * 0.25;
    final bg = Paint()
      ..shader = LinearGradient(
        begin: Alignment(-0.9 + dx, -1),
        end: Alignment(1, 0.95),
        colors: [
          accent.withValues(alpha: 0.40 * fade),
          const Color(0xFF7C3AED).withValues(alpha: 0.24 * fade),
          const Color(0xFF0EA5E9).withValues(alpha: 0.22 * fade),
          Colors.transparent,
        ],
      ).createShader(rect);
    canvas.drawRect(rect, bg);

    final center = size.center(Offset.zero);
    for (int i = 0; i < 4; i++) {
      final t = ((ambient + i * 0.22) % 1.0);
      final r = size.shortestSide * (0.18 + t * 0.78);
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white.withValues(alpha: 0.08 * fade * (1 - t)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StartBackdropPainter oldDelegate) => true;
}

class _StartSparkPainter extends CustomPainter {
  final List<_StartSpark> sparks;
  final double progress;
  final double ambient;
  final Color accent;

  _StartSparkPainter({
    required this.sparks,
    required this.progress,
    required this.ambient,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final p = _easeOutCubic(progress);
    for (int i = 0; i < 28; i++) {
      final a = (math.pi * 2 / 28) * i + ambient * math.pi * 0.6;
      final len = size.shortestSide * (0.18 + p * 0.34);
      canvas.drawLine(
        center + Offset(math.cos(a), math.sin(a)) * 82,
        center + Offset(math.cos(a), math.sin(a)) * len,
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 1.4
          ..color = accent.withValues(alpha: 0.18 * (1.0 - progress * 0.25)),
      );
    }

    for (final s in sparks) {
      final distance = s.speed * p * size.shortestSide * 0.46;
      final pos = center + Offset(math.cos(s.angle), math.sin(s.angle)) * distance;
      canvas.drawCircle(
        pos,
        s.size * (0.7 + p),
        Paint()
          ..color = s.color.withValues(alpha: s.alpha * (1.0 - progress * 0.48).clamp(0.0, 1.0))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StartSparkPainter oldDelegate) => true;
}

class _StartConfettiPainter extends CustomPainter {
  final List<_StartConfetti> shards;
  final double progress;

  _StartConfettiPainter({required this.shards, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final fade = progress < 0.86 ? 1.0 : 1.0 - ((progress - 0.86) / 0.14).clamp(0.0, 1.0);
    for (final s in shards) {
      final x = (s.x + math.sin(progress * 6 + s.phase) * 0.025) * size.width;
      final y = ((s.y + progress * s.speed) % 1.24) * size.height - size.height * 0.20;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(s.phase + progress * s.spin);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: s.w, height: s.h),
          const Radius.circular(2),
        ),
        Paint()..color = s.color.withValues(alpha: 0.78 * fade),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _StartConfettiPainter oldDelegate) => true;
}

class _StartSpark {
  final double angle;
  final double speed;
  final double size;
  final double alpha;
  final Color color;

  const _StartSpark({
    required this.angle,
    required this.speed,
    required this.size,
    required this.alpha,
    required this.color,
  });

  factory _StartSpark.make(math.Random rng) {
    const palette = [
      Color(0xFFFFFFFF),
      Color(0xFFFFD166),
      Color(0xFF55D7FF),
      Color(0xFFFF6B9D),
      Color(0xFF7CFFB2),
    ];
    return _StartSpark(
      angle: rng.nextDouble() * math.pi * 2,
      speed: 0.35 + rng.nextDouble() * 1.05,
      size: 1.5 + rng.nextDouble() * 4.2,
      alpha: 0.35 + rng.nextDouble() * 0.65,
      color: palette[rng.nextInt(palette.length)],
    );
  }
}

class _StartConfetti {
  final double x;
  final double y;
  final double speed;
  final double spin;
  final double phase;
  final double w;
  final double h;
  final Color color;

  const _StartConfetti({
    required this.x,
    required this.y,
    required this.speed,
    required this.spin,
    required this.phase,
    required this.w,
    required this.h,
    required this.color,
  });

  factory _StartConfetti.make(math.Random rng) {
    const palette = [
      Color(0xFFFFD166),
      Color(0xFF55D7FF),
      Color(0xFFFF6B9D),
      Color(0xFF7CFFB2),
      Color(0xFFB794F4),
      Color(0xFFFFFFFF),
    ];
    return _StartConfetti(
      x: rng.nextDouble(),
      y: -rng.nextDouble(),
      speed: 0.42 + rng.nextDouble() * 0.72,
      spin: 5 + rng.nextDouble() * 10,
      phase: rng.nextDouble() * math.pi * 2,
      w: 5 + rng.nextDouble() * 10,
      h: 2.4 + rng.nextDouble() * 5,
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
