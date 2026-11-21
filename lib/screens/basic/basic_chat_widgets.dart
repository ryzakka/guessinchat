// lib/screens/basic/basic_chat_widgets.dart
//
// Widget library khusus ruang BIASA (non-turnamen).
// Salin mandiri dari shared/chat_widgets — tidak bergantung ke turnamen.

import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:guessinchat/models/chat_message.dart';
import '../shared/quiz_constants.dart';
import 'package:guessinchat/app_theme.dart';
import 'package:guessinchat/screens/profile/edit_profile_screen.dart' show kFrames, ProfileFramedAvatar;

// ─────────────────────────────────────────────────────────────
// HELPERS
// ─────────────────────────────────────────────────────────────
Color _darken(Color c, [double amt = 0.18]) =>
    HSLColor.fromColor(c)
        .withLightness((HSLColor.fromColor(c).lightness - amt).clamp(0.0, 1.0))
        .toColor();

Color _lighten(Color c, [double amt = 0.12]) =>
    HSLColor.fromColor(c)
        .withLightness((HSLColor.fromColor(c).lightness + amt).clamp(0.0, 1.0))
        .toColor();

// ─────────────────────────────────────────────────────────────
// QUIZ HINT BANNER  — lebih tebal & dramatis
// ─────────────────────────────────────────────────────────────
class QuizHintBanner extends StatefulWidget {
  final bool quizOpen;
  final bool isTournamentMode;
  final int tournamentCurrent;
  final int tournamentTotal;
  final String selectedCategoryLabel;
  final String selectedDifficultyLabel;

  const QuizHintBanner({
    super.key,
    required this.quizOpen,
    required this.isTournamentMode,
    required this.tournamentCurrent,
    required this.tournamentTotal,
    required this.selectedCategoryLabel,
    required this.selectedDifficultyLabel,
  });

  @override
  State<QuizHintBanner> createState() => _QuizHintBannerState();
}

class _QuizHintBannerState extends State<QuizHintBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1600))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.quizOpen && !widget.isTournamentMode) return const SizedBox.shrink();

    if (widget.isTournamentMode) {
      final done = widget.tournamentCurrent - (widget.quizOpen ? 1 : 0);
      final frac = (widget.tournamentTotal > 0 ? done / widget.tournamentTotal : 0.0)
          .clamp(0.0, 1.0);
      return _TournamentBanner(
          done: done,
          total: widget.tournamentTotal,
          frac: frac,
          pulse: _pulse);
    }

    // Quiz aktif banner
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) => Container(
        padding: const EdgeInsets.fromLTRB(14, 9, 14, 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            AppTheme.primary.withValues(alpha: 0.11),
            AppTheme.primaryLight.withValues(alpha: 0.05),
          ]),
          border: Border(
              bottom: BorderSide(
                  color: AppTheme.primary.withValues(alpha: 0.22), width: 1.5)),
        ),
        child: Row(children: [
          // Pulsing live dot
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 10 + _pulse.value * 3,
            height: 10 + _pulse.value * 3,
            decoration: BoxDecoration(
              color: AppTheme.error,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: AppTheme.error
                        .withValues(alpha: 0.3 + _pulse.value * 0.3),
                    blurRadius: 6 + _pulse.value * 4,
                    spreadRadius: 1)
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppTheme.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text('LIVE',
                style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.error,
                    letterSpacing: 1.2)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '⚡ Kuis aktif · ${widget.selectedCategoryLabel} · ${widget.selectedDifficultyLabel}',
              style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryDark,
                  letterSpacing: 0.1),
            ),
          ),
        ]),
      ),
    );
  }
}

class _TournamentBanner extends StatelessWidget {
  final int done, total;
  final double frac;
  final Animation<double> pulse;

  const _TournamentBanner(
      {required this.done,
        required this.total,
        required this.frac,
        required this.pulse});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFBEB), Color(0xFFFFF3CC)],
        ),
        border: Border(
            bottom: BorderSide(
                color: const Color(0xFFFDE68A).withValues(alpha: 0.9),
                width: 1.5)),
        boxShadow: [
          BoxShadow(
              color: AppTheme.warningAmber.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      padding: const EdgeInsets.fromLTRB(14, 9, 14, 11),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          // Trophy badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppTheme.warningAmber, AppTheme.warning],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                    color: AppTheme.warning.withValues(alpha: 0.45),
                    blurRadius: 0,
                    offset: const Offset(0, 2.5))
              ],
            ),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Text('🏆', style: TextStyle(fontSize: 11)),
              SizedBox(width: 4),
              Text('TURNAMEN',
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 0.8)),
            ]),
          ),
          const SizedBox(width: 10),
          Text('Soal $done / $total',
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.warningBrown)),
          const Spacer(),
          AnimatedBuilder(
            animation: pulse,
            builder: (context, child) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.warningAmber
                    .withValues(alpha: 0.12 + pulse.value * 0.06),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('${(frac * 100).toInt()}%',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.warningBrown)),
            ),
          ),
        ]),
        const SizedBox(height: 8),
        // Progress bar with smooth filling animation
        Stack(children: [
          Container(
            height: 8,
            decoration: BoxDecoration(
                color: const Color(0xFFFDE68A),
                borderRadius: BorderRadius.circular(4)),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: frac),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOutCubic,
            builder: (context, animFrac, child) => Stack(
              clipBehavior: Clip.none,
              children: [
                FractionallySizedBox(
                  widthFactor: animFrac,
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          colors: [AppTheme.warningAmber, AppTheme.warning]),
                      borderRadius: BorderRadius.circular(4),
                      boxShadow: [
                        BoxShadow(
                            color: AppTheme.warningAmber.withValues(alpha: 0.6),
                            blurRadius: 6,
                            offset: const Offset(0, 1))
                      ],
                    ),
                  ),
                ),
                // Glow dot at progress tip
                if (animFrac > 0.02)
                  FractionallySizedBox(
                    widthFactor: animFrac,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        width: 14,
                        height: 14,
                        margin: const EdgeInsets.only(top: -3),
                        decoration: BoxDecoration(
                          color: AppTheme.warning,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                                color: AppTheme.warning.withValues(alpha: 0.6),
                                blurRadius: 6)
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ]),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// TIMER BADGE — full arcade countdown style
// ─────────────────────────────────────────────────────────────
// ─────────────────────────────────────────────────────────────
// TIMER BADGE — Dramatis & Sadar Kesulitan
// Threshold panik berbeda per difficulty:
//   mudah  → urgent ≤7s,  panic ≤3s
//   sedang → urgent ≤10s, panic ≤5s
//   sulit  → urgent ≤15s, panic ≤7s
// ─────────────────────────────────────────────────────────────
class TimerBadge extends StatefulWidget {
  final int secondsLeft;
  final Animation<double> shakeAnim;
  final String diffKey; // 'mudah' | 'sedang' | 'sulit'

  const TimerBadge({
    super.key,
    required this.secondsLeft,
    required this.shakeAnim,
    this.diffKey = 'mudah',
  });

  @override
  State<TimerBadge> createState() => _TimerBadgeState();
}

class _TimerBadgeState extends State<TimerBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _pulse = Tween<double>(begin: 1.0, end: 1.12).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
    _updatePulse();
  }

  @override
  void didUpdateWidget(TimerBadge old) {
    super.didUpdateWidget(old);
    if (old.secondsLeft != widget.secondsLeft) _updatePulse();
  }

  void _updatePulse() {
    final isPanic = _isPanic;
    final isUrgent = _isUrgent;
    if (isPanic) {
      if (!_pulseCtrl.isAnimating) _pulseCtrl.repeat(reverse: true);
    } else if (isUrgent) {
      if (!_pulseCtrl.isAnimating) {
        _pulseCtrl.duration = const Duration(milliseconds: 700);
        _pulseCtrl.repeat(reverse: true);
      }
    } else {
      _pulseCtrl.stop();
      _pulseCtrl.value = 0.0;
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  // ── Threshold per difficulty ───────────────────────────────
  int get _urgentThreshold => switch (widget.diffKey) {
    'sulit'  => 15,
    'sedang' => 10,
    _        => 7,
  };

  int get _panicThreshold => switch (widget.diffKey) {
    'sulit'  => 7,
    'sedang' => 5,
    _        => 3,
  };

  bool get _isUrgent => widget.secondsLeft <= _urgentThreshold;
  bool get _isPanic  => widget.secondsLeft <= _panicThreshold;

  // ── Warna per difficulty × fase ──────────────────────────
  Color get _color {
    if (_isPanic) return AppTheme.error;
    if (_isUrgent) {
      return switch (widget.diffKey) {
        'sulit'  => const Color(0xFFDC2626), // merah tua — hard langsung merah
        'sedang' => AppTheme.orange,
        _        => AppTheme.warningAmber,
      };
    }
    return switch (widget.diffKey) {
      'sulit'  => AppTheme.error.withValues(alpha: 0.75),
      'sedang' => AppTheme.orange,
      _        => AppTheme.primary,
    };
  }

  String get _emoji {
    if (_isPanic) {
      return switch (widget.diffKey) {
        'sulit'  => '💀',
        'sedang' => '🚨',
        _        => '😱',
      };
    }
    if (_isUrgent) {
      return switch (widget.diffKey) {
        'sulit'  => '🔥',
        'sedang' => '⏰',
        _        => '⚠️',
      };
    }
    return '⏱️';
  }

  @override
  Widget build(BuildContext context) {
    final fraction = (widget.secondsLeft / 30.0).clamp(0.0, 1.0);
    final color    = _color;
    final dark     = _darken(color, 0.15);

    // Skala shake lebih agresif untuk hard
    final shakeIntensity = switch (widget.diffKey) {
      'sulit'  => _isPanic ? 5.0 : (_isUrgent ? 3.0 : 0.0),
      'sedang' => _isPanic ? 3.5 : (_isUrgent ? 1.5 : 0.0),
      _        => _isPanic ? 2.5 : 0.0,
    };

    Widget badge = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.symmetric(
        horizontal: _isPanic ? 12.0 : 10.0,
        vertical:   _isPanic ? 7.0  : 6.0,
      ),
      decoration: BoxDecoration(
        gradient: _isPanic
            ? LinearGradient(colors: [
          color.withValues(alpha: 0.22),
          color.withValues(alpha: 0.10),
        ])
            : _isUrgent
            ? LinearGradient(colors: [
          color.withValues(alpha: 0.12),
          color.withValues(alpha: 0.04),
        ])
            : null,
        color: _isPanic || _isUrgent ? null : AppTheme.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: color.withValues(alpha: _isPanic ? 0.70 : _isUrgent ? 0.40 : 0.25),
          width: _isPanic ? 2.0 : 1.5,
        ),
        boxShadow: _isPanic
            ? [
          BoxShadow(
              color: color.withValues(alpha: 0.35),
              blurRadius: 12,
              spreadRadius: 1),
          BoxShadow(
              color: dark.withValues(alpha: 0.20),
              blurRadius: 0,
              offset: const Offset(0, 2)),
        ]
            : _isUrgent
            ? [BoxShadow(
            color: color.withValues(alpha: 0.18),
            blurRadius: 8)]
            : null,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(_emoji, style: TextStyle(fontSize: _isPanic ? 15 : 12)),
        const SizedBox(width: 5),
        // Progress bar
        SizedBox(
          width: _isPanic ? 28 : 34,
          height: _isPanic ? 6 : 5,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: fraction,
              backgroundColor: color.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: _isPanic ? 6 : 5,
            ),
          ),
        ),
        const SizedBox(width: 6),
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 150),
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w900,
            fontSize: _isPanic ? 17 : _isUrgent ? 14 : 13,
            letterSpacing: -0.5,
          ),
          child: Text('${widget.secondsLeft}s'),
        ),
      ]),
    );

    // Pulse scale saat urgent/panic
    if (_isUrgent) {
      badge = ScaleTransition(scale: _pulse, child: badge);
    }

    // Shake horizontal saat urgent+, lebih gila saat panic
    if (_isUrgent) {
      badge = AnimatedBuilder(
        animation: widget.shakeAnim,
        builder: (_, child) {
          final dx = shakeIntensity > 0
              ? sin(widget.shakeAnim.value * pi * 6) * shakeIntensity
              : 0.0;
          return Transform.translate(offset: Offset(dx, 0), child: child);
        },
        child: badge,
      );
    }

    return badge;
  }
}

// ─────────────────────────────────────────────────────────────
// STREAK BADGE — fire-tier upgrades
// ─────────────────────────────────────────────────────────────
class StreakBadge extends StatefulWidget {
  final int streak;
  final String multiplierText;
  const StreakBadge({super.key, required this.streak, required this.multiplierText});

  @override
  State<StreakBadge> createState() => _StreakBadgeState();
}

class _StreakBadgeState extends State<StreakBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wobble;

  @override
  void initState() {
    super.initState();
    _wobble = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _wobble.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (String emoji, Color c1, Color c2, String label) = widget.streak >= 6
        ? ('🌋', const Color(0xFFDC2626), const Color(0xFF7F1D1D), 'INFERNO')
        : widget.streak >= 4
        ? ('🔥', AppTheme.error, const Color(0xFF9B1C1C), 'ON FIRE')
        : widget.streak == 3
        ? ('💥', AppTheme.orange, const Color(0xFF9A3412), 'HOT')
        : ('✨', AppTheme.warningAmber, const Color(0xFF92400E), 'STREAK');

    return AnimatedBuilder(
      animation: _wobble,
      builder: (context, child) => Transform.rotate(
        angle: (_wobble.value - 0.5) * 0.06,
        child: child,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [c1, c2],
              begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: c1.withValues(alpha: 0.5), blurRadius: 10, spreadRadius: 0),
            BoxShadow(color: c2.withValues(alpha: 0.5), blurRadius: 0, offset: const Offset(0, 2.5)),
          ],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(emoji, style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 4),
          Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('×${widget.multiplierText}',
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.3)),
            Text(label,
                style: TextStyle(
                    fontSize: 7.5, fontWeight: FontWeight.w800,
                    color: Colors.white.withValues(alpha: 0.85), letterSpacing: 0.8)),
          ]),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// POINTS BADGE — bigger, bolder, tiered
// ─────────────────────────────────────────────────────────────
class PointsBadge extends StatelessWidget {
  final String difficultyKey;
  const PointsBadge({super.key, required this.difficultyKey});

  @override
  Widget build(BuildContext context) {
    final int point = kDifficultyPoints[difficultyKey] ?? 1;
    final (Color c1, Color c2, String emoji, String label) = switch (difficultyKey) {
      'sulit' => (AppTheme.error, _darken(AppTheme.error), '🔥', 'HARD'),
      'sedang' => (AppTheme.orange, _darken(AppTheme.orange), '⚡', 'MED'),
      _ => (AppTheme.success, _darken(AppTheme.success), '⭐', 'EASY'),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
            colors: [c1.withValues(alpha: 0.16), c1.withValues(alpha: 0.07)]),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c1.withValues(alpha: 0.35), width: 1.5),
        boxShadow: [
          BoxShadow(color: c2.withValues(alpha: 0.35), blurRadius: 0, offset: const Offset(0, 2))
        ],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(emoji, style: const TextStyle(fontSize: 12)),
        const SizedBox(width: 5),
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text('+$point poin',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: c2, letterSpacing: -0.3)),
          Text(label,
              style: TextStyle(fontSize: 7.5, fontWeight: FontWeight.w800, color: c1, letterSpacing: 0.8)),
        ]),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// OPTION BUTTON — Arcade game-show style dengan bounce + reveal
// ─────────────────────────────────────────────────────────────
class OptionButton extends StatefulWidget {
  final String optionKey;
  final String label;
  final String correctKey;
  final String? myChosenKey;
  final bool hasAnswered;
  final bool isClosed;
  final VoidCallback? onTap;
  final Color? accentColor;

  const OptionButton({
    super.key,
    required this.optionKey,
    required this.label,
    required this.correctKey,
    required this.myChosenKey,
    required this.hasAnswered,
    required this.isClosed,
    this.onTap,
    this.accentColor,
  });

  @override
  State<OptionButton> createState() => _OptionButtonState();
}

class _OptionButtonState extends State<OptionButton>
    with TickerProviderStateMixin {
  late final AnimationController _pressCtrl;
  late final Animation<double> _pressScale;

  // Pulse animation untuk jawaban yang benar
  late final AnimationController _pulseCtrl;

  // NEW: Animasi getar (shake) untuk jawaban salah yang spektakuler
  late final AnimationController _wrongShakeCtrl;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 85));
    _pressScale = Tween<double>(begin: 1.0, end: 0.95)
        .animate(CurvedAnimation(parent: _pressCtrl, curve: Curves.easeOut));

    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);

    _wrongShakeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
  }

  @override
  void didUpdateWidget(OptionButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Deteksi momen kuis ditutup dan user memilih jawaban yang salah
    if (!oldWidget.isClosed && widget.isClosed) {
      final isSelected = widget.myChosenKey == widget.optionKey;
      final isCorrectAnswer = widget.optionKey == widget.correctKey;
      if (isSelected && !isCorrectAnswer) {
        _wrongShakeCtrl.forward(from: 0); // Ledakkan animasi getar!
      }
    }
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    _pulseCtrl.dispose();
    _wrongShakeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _wrongShakeCtrl,
      builder: (context, child) {
        // Efek getar horizontal (shake) + sedikit rotasi (geleng kepala)
        final val = _wrongShakeCtrl.value;
        final shake = sin(val * pi * 8) * 10 * (1 - val); // Damped sine wave
        final rotate = sin(val * pi * 8) * 0.04 * (1 - val);
        return Transform.translate(
          offset: Offset(shake, 0),
          child: Transform.rotate(
            angle: rotate,
            child: child,
          ),
        );
      },
      child: GestureDetector(
        onTap: (!widget.hasAnswered && !widget.isClosed)
            ? () {
          HapticFeedback.lightImpact();
          _pressCtrl.forward().then((_) => _pressCtrl.reverse());
          widget.onTap?.call();
        }
            : null,
        onTapDown: (!widget.hasAnswered && !widget.isClosed) ? (_) => _pressCtrl.forward() : null,
        onTapCancel: (!widget.hasAnswered && !widget.isClosed) ? () => _pressCtrl.reverse() : null,
        child: ScaleTransition(
          scale: _pressScale,
          child: AnimatedBuilder(
            // Gabungkan dua animasi untuk bisa membuat color-flash berirama dengan getaran
              animation: Listenable.merge([_pulseCtrl, _wrongShakeCtrl]),
              builder: (context, child) {
                final accent = widget.accentColor ?? AppTheme.primary;
                final isSelected = widget.myChosenKey == widget.optionKey;
                final isCorrectAnswer = widget.optionKey == widget.correctKey;
                final canTap = !widget.hasAnswered && !widget.isClosed;

                // Per-key arcade colors
                final keyColorMap = {
                  'A': const Color(0xFF6366F1), // indigo
                  'B': const Color(0xFF0EA5E9), // sky
                  'C': const Color(0xFFF59E0B), // amber
                  'D': const Color(0xFFEF4444), // red
                };
                final keyColor = keyColorMap[widget.optionKey] ?? accent;
                final keyDark = _darken(keyColor);

                // State-based decoration
                Color? bgColor;
                Gradient? bgGradient;
                Color borderColor;
                Color textColor;
                Color keyBg, keyFg;
                Widget? trailingWidget;
                List<BoxShadow> shadows = [];

                if (widget.isClosed && isCorrectAnswer) {
                  bgGradient = const LinearGradient(
                      colors: [Color(0xFFF0FDF4), Color(0xFFDCFCE7)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight);
                  borderColor = AppTheme.success;
                  textColor = AppTheme.successMid;
                  keyBg = AppTheme.success; keyFg = Colors.white;
                  trailingWidget = Container(
                    width: 28, height: 28,
                    decoration: BoxDecoration(
                      color: AppTheme.success,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: AppTheme.success.withValues(alpha: 0.5), blurRadius: 8)],
                    ),
                    child: const Center(child: Icon(Icons.check_rounded, color: Colors.white, size: 16)),
                  );
                  // Tambahkan efek breathing pada shadow saat benar
                  shadows = [
                    BoxShadow(
                        color: AppTheme.success.withValues(alpha: 0.25 + (_pulseCtrl.value * 0.15)),
                        blurRadius: 12 + (_pulseCtrl.value * 8),
                        offset: const Offset(0, 4)),
                    BoxShadow(color: _darken(AppTheme.success).withValues(alpha: 0.5), blurRadius: 0, offset: const Offset(0, 3)),
                  ];
                } else if (widget.isClosed && isSelected) {
                  // BOMBASTIC WRONG ANSWER STYLE
                  final flashVal = sin(_wrongShakeCtrl.value * pi); // 0 -> 1 -> 0

                  // Mengkilap putih lalu kembali merah pastel
                  final lightColor = Color.lerp(const Color(0xFFFFF1F2), Colors.white, flashVal)!;
                  final darkColor = Color.lerp(const Color(0xFFFFE4E6), const Color(0xFFFFC1C5), flashVal)!;

                  bgGradient = LinearGradient(
                      colors: [lightColor, darkColor],
                      begin: Alignment.topLeft, end: Alignment.bottomRight);

                  borderColor = Color.lerp(AppTheme.error.withValues(alpha: 0.6), AppTheme.error, flashVal)!;
                  textColor = AppTheme.errorDark;
                  keyBg = AppTheme.error; keyFg = Colors.white;

                  // Ikon 'X' pop-out dan menyala keras sesaat
                  trailingWidget = Container(
                    width: 28 + (flashVal * 6),
                    height: 28 + (flashVal * 6),
                    decoration: BoxDecoration(
                      color: AppTheme.error,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                            color: AppTheme.error.withValues(alpha: 0.4 + (flashVal * 0.4)),
                            blurRadius: 6 + (flashVal * 10),
                            offset: const Offset(0, 2))
                      ],
                    ),
                    child: Center(child: Icon(Icons.close_rounded, color: Colors.white, size: 16 + (flashVal * 4))),
                  );

                  shadows = [
                    BoxShadow(
                        color: AppTheme.error.withValues(alpha: 0.25 + (flashVal * 0.2)),
                        blurRadius: 12 + (flashVal * 10),
                        offset: const Offset(0, 4)),
                    BoxShadow(color: _darken(AppTheme.error).withValues(alpha: 0.5), blurRadius: 0, offset: const Offset(0, 3)),
                  ];
                } else if (widget.isClosed) {
                  bgColor = const Color(0xFFF8FAFB);
                  borderColor = AppTheme.border;
                  textColor = AppTheme.textHint;
                  keyBg = const Color(0xFFEFF2F6); keyFg = AppTheme.textHint;
                } else if (widget.hasAnswered && isSelected) {
                  bgGradient = LinearGradient(colors: [
                    accent.withValues(alpha: 0.10), accent.withValues(alpha: 0.04)
                  ]);
                  borderColor = accent;
                  textColor = _darken(accent);
                  keyBg = accent; keyFg = Colors.white;
                  trailingWidget = Container(
                    width: 28, height: 28,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                      border: Border.all(color: accent, width: 2),
                    ),
                    child: Center(child: Container(
                      width: 10, height: 10,
                      decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                    )),
                  );
                  shadows = [
                    BoxShadow(color: _darken(accent).withValues(alpha: 0.45), blurRadius: 0, offset: const Offset(0, 3)),
                  ];
                } else if (widget.hasAnswered) {
                  bgColor = const Color(0xFFF8FAFB);
                  borderColor = AppTheme.border;
                  textColor = AppTheme.textHint;
                  keyBg = const Color(0xFFEFF2F6); keyFg = AppTheme.textHint;
                } else {
                  // Default tappable
                  bgColor = Colors.white;
                  borderColor = keyColor.withValues(alpha: 0.28);
                  textColor = AppTheme.textPrimary;
                  keyBg = keyColor.withValues(alpha: 0.10);
                  keyFg = keyColor;
                  shadows = [
                    BoxShadow(color: keyDark.withValues(alpha: 0.22), blurRadius: 0, offset: const Offset(0, 3)),
                    BoxShadow(color: AppTheme.shadow.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4)),
                  ];
                }

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: bgGradient == null ? bgColor : null,
                    gradient: bgGradient,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                        color: borderColor,
                        width: isSelected || (widget.isClosed && isCorrectAnswer) ? 2.0 : 1.5),
                    boxShadow: shadows,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                    child: Row(children: [
                      // Key badge — arcade letter chip
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          gradient: !canTap && !isSelected && !(widget.isClosed && isCorrectAnswer)
                              ? null
                              : LinearGradient(colors: [keyBg, _darken(keyBg, 0.06)],
                              begin: Alignment.topLeft, end: Alignment.bottomRight),
                          color: canTap || isSelected || (widget.isClosed && isCorrectAnswer)
                              ? null : const Color(0xFFEFF2F6),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: keyFg.withValues(alpha: 0.25), width: 1),
                          boxShadow: canTap
                              ? [BoxShadow(color: keyDark.withValues(alpha: 0.30), blurRadius: 0, offset: const Offset(0, 2.5))]
                              : null,
                        ),
                        child: Center(
                          child: Text(widget.optionKey,
                              style: TextStyle(
                                  fontWeight: FontWeight.w900, fontSize: 15, color: keyFg)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(widget.label,
                            style: TextStyle(
                                fontSize: 13.5,
                                color: textColor,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.none,
                                height: 1.38)),
                      ),
                      if (trailingWidget != null) ...[
                        const SizedBox(width: 8),
                        trailingWidget!,
                      ],
                    ]),
                  ),
                );
              }
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// MESSAGE BUBBLE — Animasi Masuk Pop-In Dinamis
// ─────────────────────────────────────────────────────────────
class MessageBubble extends StatefulWidget {
  final ChatMessage msg;
  final bool isMe;
  final Color avatarColor;
  final String initials;
  final String avatarFrame;
  final VoidCallback? onAvatarTap;
  final bool isGrouped;
  final bool isLastInGroup;

  const MessageBubble({
    super.key,
    required this.msg,
    required this.isMe,
    required this.avatarColor,
    required this.initials,
    this.avatarFrame = 'none',
    this.onAvatarTap,
    this.isGrouped = false,
    this.isLastInGroup = true,
  });

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble>
    with TickerProviderStateMixin {
  late final AnimationController _press;
  late final Animation<double> _scale;

  // Animasi masuk (Pop-In)
  late final AnimationController _enterCtrl;
  late final Animation<double> _enterScale;
  late final Animation<double> _enterOpacity;

  @override
  void initState() {
    super.initState();
    _press = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 80));
    _scale = Tween<double>(begin: 1.0, end: 0.97)
        .animate(CurvedAnimation(parent: _press, curve: Curves.easeOut));

    _enterCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    _enterScale = Tween<double>(begin: 0.85, end: 1.0)
        .animate(CurvedAnimation(parent: _enterCtrl, curve: Curves.easeOutBack));
    _enterOpacity = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _enterCtrl, curve: Curves.easeOut));

    // Menjalankan animasi saat bubble pertama kali dirender
    _enterCtrl.forward();
  }

  @override
  void dispose() {
    _press.dispose();
    _enterCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Bot / system message → pill style
    if (widget.msg.isBot) {
      return FadeTransition(
        opacity: _enterOpacity,
        child: ScaleTransition(
          scale: _enterScale,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Text(widget.msg.text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w500)),
              ),
            ),
          ),
        ),
      );
    }

    final time =
        '${widget.msg.createdAt.hour.toString().padLeft(2, '0')}:${widget.msg.createdAt.minute.toString().padLeft(2, '0')}';
    final showAvatar = !widget.isMe && widget.isLastInGroup;
    final showName = !widget.isMe && !widget.isGrouped;
    final bottomGap = widget.isLastInGroup ? 8.0 : 2.0;

    // Bubble corner radii — grouped style
    final double tl = widget.isGrouped && !widget.isMe ? 6 : 20;
    final double tr = widget.isGrouped && widget.isMe ? 6 : 20;
    final double bl = widget.isLastInGroup && !widget.isMe ? 6 : 20;
    final double br = widget.isLastInGroup && widget.isMe ? 6 : 20;

    final myDecoration = BoxDecoration(
      gradient: const LinearGradient(
          colors: [AppTheme.primaryLight, AppTheme.primaryDark],
          begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.only(
          topLeft: Radius.circular(tl), topRight: Radius.circular(tr),
          bottomLeft: Radius.circular(bl), bottomRight: Radius.circular(br)),
      boxShadow: [
        BoxShadow(color: AppTheme.primaryDark.withValues(alpha: 0.42),
            blurRadius: 0, offset: const Offset(0, 2.5)),
        BoxShadow(color: AppTheme.primary.withValues(alpha: 0.18),
            blurRadius: 8, offset: const Offset(0, 3)),
      ],
    );

    final theirDecoration = BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.only(
          topLeft: Radius.circular(tl), topRight: Radius.circular(tr),
          bottomLeft: Radius.circular(bl), bottomRight: Radius.circular(br)),
      border: Border.all(color: widget.avatarColor.withValues(alpha: 0.2), width: 1.5),
      boxShadow: [
        BoxShadow(color: widget.avatarColor.withValues(alpha: 0.12),
            blurRadius: 0, offset: const Offset(0, 2)),
        BoxShadow(color: AppTheme.shadow.withValues(alpha: 0.04),
            blurRadius: 6, offset: const Offset(0, 2)),
      ],
    );

    return FadeTransition(
      opacity: _enterOpacity,
      child: ScaleTransition(
        scale: _enterScale,
        alignment: widget.isMe ? Alignment.bottomRight : Alignment.bottomLeft,
        child: Padding(
          padding: EdgeInsets.only(
              bottom: bottomGap,
              left: widget.isMe ? 52 : 0,
              right: widget.isMe ? 0 : 52),
          child: Row(
            mainAxisAlignment:
            widget.isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Avatar (others only)
              if (!widget.isMe)
                showAvatar
                    ? GestureDetector(
                  onTap: widget.onAvatarTap,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 7, bottom: 1),
                    child: ProfileFramedAvatar(
                      emoji: widget.initials,
                      color: widget.avatarColor,
                      frame: kFrames.firstWhere(
                              (f) => f.id == widget.avatarFrame,
                          orElse: () => kFrames[0]),
                      size: 34,
                    ),
                  ),
                )
                    : const SizedBox(width: 41),

              // Bubble
              Flexible(
                child: GestureDetector(
                  onTapDown: (_) => _press.forward(),
                  onTapUp: (_) => _press.reverse(),
                  onTapCancel: () => _press.reverse(),
                  child: ScaleTransition(
                    scale: _scale,
                    child: Column(
                      crossAxisAlignment: widget.isMe
                          ? CrossAxisAlignment.end
                          : CrossAxisAlignment.start,
                      children: [
                        // Sender name
                        if (showName)
                          Padding(
                            padding: const EdgeInsets.only(left: 4, bottom: 3),
                            child: Text(widget.msg.sender,
                                style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: widget.avatarColor,
                                    letterSpacing: 0.1)),
                          ),

                        // Main bubble
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                          constraints: const BoxConstraints(maxWidth: 520),
                          decoration: widget.isMe ? myDecoration : theirDecoration,
                          child: Stack(children: [
                            if (widget.isMe)
                              Positioned(
                                top: -9, left: -14, right: -14,
                                child: Container(
                                  height: 14,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(colors: [
                                      Colors.white.withValues(alpha: 0.24),
                                      Colors.white.withValues(alpha: 0.0),
                                    ], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                                  ),
                                ),
                              ),
                            Text(widget.msg.text,
                                style: TextStyle(
                                    color: widget.isMe ? Colors.white : AppTheme.textPrimary,
                                    fontSize: 13.5,
                                    height: 1.42)),
                          ]),
                        ),

                        // Timestamp
                        Padding(
                          padding: const EdgeInsets.only(top: 3, left: 2, right: 2),
                          child: Text(time,
                              style: TextStyle(
                                  fontSize: 9.5,
                                  color: widget.isMe
                                      ? AppTheme.primaryDark.withValues(alpha: 0.55)
                                      : AppTheme.textHint,
                                  fontWeight: FontWeight.w500)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// CHAT INPUT BAR — arcade send button
// ─────────────────────────────────────────────────────────────
class ChatInputBar extends StatefulWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback? onQuizTap;
  final bool isBotProcessing;
  final bool quizOpen;
  final bool showQuizButton;
  final Color? accentColor;

  /// Batas lebar isi input (layar lebar). null = penuh.
  final double? maxContentWidth;

  const ChatInputBar({
    super.key,
    required this.controller,
    required this.onSend,
    this.onQuizTap,
    this.isBotProcessing = false,
    this.quizOpen = false,
    this.showQuizButton = true,
    this.accentColor,
    this.maxContentWidth,
  });

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar>
    with SingleTickerProviderStateMixin {
  late final FocusNode _focus;
  late final AnimationController _sendAnim;
  late final Animation<double> _sendScale;
  bool _focused = false;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _focus = FocusNode()
      ..addListener(() => setState(() => _focused = _focus.hasFocus));
    _sendAnim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 100));
    _sendScale = Tween<double>(begin: 1.0, end: 0.88)
        .animate(CurvedAnimation(parent: _sendAnim, curve: Curves.easeOut));
    _hasText = widget.controller.text.trim().isNotEmpty;
    widget.controller.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    if (mounted) setState(() => _hasText = widget.controller.text.trim().isNotEmpty);
  }

  @override
  void dispose() { widget.controller.removeListener(_onTextChanged);
  _focus.dispose();
  _sendAnim.dispose();
  super.dispose();
  }

  void _send() {
    if (!_hasText) return;
    HapticFeedback.mediumImpact();
    _sendAnim.forward().then((_) => _sendAnim.reverse());
    widget.onSend();
  }

  @override
  Widget build(BuildContext context) {
    final ac = widget.accentColor ?? AppTheme.primary;
    final acDark = _darken(ac);
    final disabled = widget.isBotProcessing || widget.quizOpen;
    final canSend = _hasText && !disabled;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: _focused ? ac.withValues(alpha: 0.28) : const Color(0xFFE8EDF4),
            width: _focused ? 1.5 : 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: _focused
                ? ac.withValues(alpha: 0.20) // Glow lebih terang
                : AppTheme.shadow.withValues(alpha: 0.05),
            blurRadius: _focused ? 20 : 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxWidth: widget.maxContentWidth ?? double.infinity),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                // Quiz button — hanya tampil di ruang biasa
                if (widget.showQuizButton) ...[
                  _QuizActionBtn(
                      onTap: disabled ? null : widget.onQuizTap,
                      quizOpen: widget.quizOpen,
                      accent: ac),
                  const SizedBox(width: 8),
                ],

                // Input field
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    constraints: const BoxConstraints(maxHeight: 120),
                    decoration: BoxDecoration(
                      color: _focused ? Colors.white : const Color(0xFFF5F7FA),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: _focused ? ac.withValues(alpha: 0.5) : const Color(0xFFE2E8F0),
                        width: _focused ? 2.0 : 1.2,
                      ),
                      boxShadow: _focused
                          ? [BoxShadow(color: ac.withValues(alpha: 0.1), blurRadius: 14)]
                          : null,
                    ),
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focus,
                      textCapitalization: TextCapitalization.sentences,
                      maxLines: null,
                      style: const TextStyle(
                          fontSize: 13.5, height: 1.4, color: AppTheme.textPrimary),
                      decoration: InputDecoration(
                        hintText: disabled
                            ? (widget.quizOpen ? '⏳ Kuis sedang berlangsung...' : 'Menunggu...')
                            : 'Tulis pesan...',
                        hintStyle: const TextStyle(color: AppTheme.textHint, fontSize: 13.5),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      ),
                      onSubmitted: (_) => _send(),
                      enabled: !disabled,
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // Send button — arcade style
                ScaleTransition(
                  scale: _sendScale,
                  child: GestureDetector(
                    onTapDown: canSend ? (_) => _sendAnim.forward() : null,
                    onTapUp: canSend ? (_) { _sendAnim.reverse(); _send(); } : null,
                    onTapCancel: canSend ? () => _sendAnim.reverse() : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: canSend
                            ? LinearGradient(colors: [_lighten(ac, 0.05), acDark],
                            begin: Alignment.topLeft, end: Alignment.bottomRight)
                            : null,
                        color: canSend ? null : const Color(0xFFF0F4F8),
                        borderRadius: BorderRadius.circular(16),
                        border: canSend
                            ? null
                            : Border.all(color: AppTheme.border, width: 1.5),
                        boxShadow: canSend
                            ? [
                          BoxShadow(color: acDark.withValues(alpha: 0.55),
                              blurRadius: 0, offset: const Offset(0, 3.5)),
                          BoxShadow(color: ac.withValues(alpha: 0.28),
                              blurRadius: 12, offset: const Offset(0, 5)),
                        ]
                            : null,
                      ),
                      child: Stack(children: [
                        if (canSend)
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
                        Center(
                          child: Icon(
                            canSend ? Icons.send_rounded : Icons.send_outlined,
                            color: canSend ? Colors.white : AppTheme.textHint,
                            size: 20,
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Quiz action button — big & playful
class _QuizActionBtn extends StatefulWidget {
  final VoidCallback? onTap;
  final bool quizOpen;
  final Color accent;
  const _QuizActionBtn({required this.onTap, required this.quizOpen, required this.accent});

  @override
  State<_QuizActionBtn> createState() => _QuizActionBtnState();
}

class _QuizActionBtnState extends State<_QuizActionBtn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wiggle;

  @override
  void initState() {
    super.initState();
    _wiggle = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _wiggle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.onTap != null && !widget.quizOpen;
    final dark = _darken(widget.accent);

    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _wiggle,
        builder: (context, child) => Transform.rotate(
          angle: active ? (_wiggle.value - 0.5) * 0.08 : 0,
          child: child,
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: active
                ? LinearGradient(colors: [widget.accent, dark],
                begin: Alignment.topLeft, end: Alignment.bottomRight)
                : null,
            color: widget.quizOpen
                ? const Color(0xFFFFF8E0)
                : active ? null : const Color(0xFFF0F4F8),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.quizOpen
                  ? AppTheme.warningAmber.withValues(alpha: 0.5)
                  : active ? dark.withValues(alpha: 0.0) : AppTheme.border,
              width: 1.5,
            ),
            boxShadow: active
                ? [
              BoxShadow(color: dark.withValues(alpha: 0.5),
                  blurRadius: 0, offset: const Offset(0, 3)),
              BoxShadow(color: widget.accent.withValues(alpha: 0.25),
                  blurRadius: 10, offset: const Offset(0, 4)),
            ]
                : null,
          ),
          child: Stack(children: [
            if (active)
              Positioned(
                top: 0, left: 0, right: 0,
                child: Container(
                  height: 20,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      Colors.white.withValues(alpha: 0.28),
                      Colors.white.withValues(alpha: 0.0),
                    ], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                ),
              ),
            Center(
              child: Text(
                widget.quizOpen ? '⏳' : '🎯',
                style: const TextStyle(fontSize: 22),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// PLAYER JOIN BANNER — lebih dramatis, bounce masuk dari atas
// ─────────────────────────────────────────────────────────────
class PlayerJoinBanner extends StatefulWidget {
  final String name;
  final bool visible;
  final bool isReturn;

  const PlayerJoinBanner({
    super.key,
    required this.name,
    required this.visible,
    this.isReturn = false,
  });

  @override
  State<PlayerJoinBanner> createState() => _PlayerJoinBannerState();
}

class _PlayerJoinBannerState extends State<PlayerJoinBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 420));
    _slide = Tween<Offset>(begin: const Offset(0, -1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    if (widget.visible) _ctrl.forward();
  }

  @override
  void didUpdateWidget(PlayerJoinBanner old) {
    super.didUpdateWidget(old);
    if (widget.visible && !old.visible) _ctrl.forward(from: 0);
    if (!widget.visible && old.visible) _ctrl.reverse();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.isReturn ? AppTheme.primary : AppTheme.success;
    final dark = _darken(color);

    return SlideTransition(
      position: _slide,
      child: FadeTransition(
        opacity: _fade,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              color.withValues(alpha: 0.12),
              color.withValues(alpha: 0.04),
            ]),
            border: Border(
                bottom: BorderSide(color: color.withValues(alpha: 0.25), width: 1.5)),
            boxShadow: [
              BoxShadow(color: color.withValues(alpha: 0.15),
                  blurRadius: 12, offset: const Offset(0, 4)),
            ],
          ),
          child: Row(children: [
            // Icon
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [color, dark],
                    begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(11),
                boxShadow: [
                  BoxShadow(color: dark.withValues(alpha: 0.5),
                      blurRadius: 0, offset: const Offset(0, 2.5))
                ],
              ),
              child: Center(
                child: Text(widget.isReturn ? '👋' : '🎉',
                    style: const TextStyle(fontSize: 17)),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: RichText(
                text: TextSpan(
                  style: const TextStyle(fontSize: 13.5, color: AppTheme.textPrimary),
                  children: [
                    TextSpan(text: widget.name,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    TextSpan(
                      text: widget.isReturn ? ' kembali ke arena!' : ' bergabung ke arena!',
                      style: TextStyle(
                          color: AppTheme.textSecondary.withValues(alpha: 0.85),
                          fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [color, dark],
                    begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: dark.withValues(alpha: 0.45),
                      blurRadius: 0, offset: const Offset(0, 2))
                ],
              ),
              child: Text(widget.isReturn ? 'Kembali' : 'Baru! 🎊',
                  style: const TextStyle(
                      fontSize: 10.5, fontWeight: FontWeight.w800, color: Colors.white)),
            ),
          ]),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// PLAYER PROFILE SHEET
// ─────────────────────────────────────────────────────────────
class PlayerProfileSheet extends StatelessWidget {
  final String playerName;
  final Map<String, dynamic>? profileData;
  final int totalScore;
  final Color avatarColor;
  final String initials;

  const PlayerProfileSheet({
    super.key,
    required this.playerName,
    required this.profileData,
    required this.totalScore,
    required this.avatarColor,
    required this.initials,
  });

  @override
  Widget build(BuildContext context) {
    final int totalAnswered = (profileData?['total_answered'] as int?) ?? 0;
    final int totalCorrect = (profileData?['total_correct'] as int?) ?? 0;
    final int totalGames = (profileData?['total_games'] as int?) ?? 0;
    final double accuracy =
    totalAnswered > 0 ? totalCorrect / totalAnswered * 100 : 0;
    final int xp = totalCorrect * 10 + totalGames * 5;
    final int level = _levelFromXp(xp);
    final String badge = _badgeForLevel(level);
    final bool isEmoji =
        initials.runes.length == 1 && initials.codeUnitAt(0) > 255;
    final dark = _darken(avatarColor);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Colored handle
        Center(
          child: Container(
            width: 44, height: 5,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [avatarColor, dark]),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
        const SizedBox(height: 22),

        // Avatar dengan animasi Elastic Bouncing (Pop-in)
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 600),
          curve: Curves.elasticOut,
          builder: (context, val, child) => Transform.scale(
            scale: val,
            child: child,
          ),
          child: Stack(alignment: Alignment.center, children: [
            // Glow
            Container(
              width: 100, height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  avatarColor.withValues(alpha: 0.3),
                  Colors.transparent,
                ]),
              ),
            ),
            // Ring
            Container(
              width: 90, height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [avatarColor, dark],
                    begin: Alignment.topLeft, end: Alignment.bottomRight),
                boxShadow: [
                  BoxShadow(color: dark.withValues(alpha: 0.45), blurRadius: 0, offset: const Offset(0, 4)),
                  BoxShadow(color: avatarColor.withValues(alpha: 0.25), blurRadius: 16, spreadRadius: 2),
                ],
              ),
            ),
            // White inset
            Container(
              width: 84, height: 84,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            ),
            // Avatar content
            Container(
              width: 78, height: 78,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [
                  avatarColor.withValues(alpha: 0.18),
                  avatarColor.withValues(alpha: 0.08),
                ], begin: Alignment.topLeft, end: Alignment.bottomRight),
              ),
              child: Center(
                child: Text(initials,
                    style: TextStyle(
                        fontSize: isEmoji ? 36 : 30,
                        color: avatarColor,
                        fontWeight: FontWeight.w900)),
              ),
            ),
            // Level pip
            Positioned(
              bottom: 2, right: 2,
              child: Container(
                width: 26, height: 26,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [avatarColor, dark],
                      begin: Alignment.topLeft, end: Alignment.bottomRight),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Center(
                  child: Text('$level',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white)),
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 14),

        Text(playerName,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900,
                color: AppTheme.textPrimary, letterSpacing: -0.5)),
        const SizedBox(height: 6),

        if (badge.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [avatarColor.withValues(alpha: 0.14),
                avatarColor.withValues(alpha: 0.06)]),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: avatarColor.withValues(alpha: 0.3), width: 1.5),
              boxShadow: [BoxShadow(color: dark.withValues(alpha: 0.28),
                  blurRadius: 0, offset: const Offset(0, 1.5))],
            ),
            child: Text(badge,
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: dark)),
          ),

        const SizedBox(height: 20),

        // Stats grid — 2×2
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xFFF8FAFC), Color(0xFFF1F5F9)],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppTheme.border, width: 1.5),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            MiniStat(label: 'Akurasi', value: '${accuracy.toStringAsFixed(0)}%',
                emoji: '🎯', accent: AppTheme.primary),
            _VSep(),
            MiniStat(label: 'Total Poin', value: '$totalScore',
                emoji: '⭐', accent: AppTheme.warningAmber),
            _VSep(),
            MiniStat(label: 'Game', value: '$totalGames',
                emoji: '🎮', accent: AppTheme.emerald),
          ]),
        ),

        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity,
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.border),
              ),
              child: const Center(
                child: Text('Tutup',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14,
                        color: AppTheme.textSecondary)),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  int _levelFromXp(int xp) {
    if (xp >= 5000) return 10;
    if (xp >= 2500) return 9;
    if (xp >= 1500) return 8;
    if (xp >= 900) return 7;
    if (xp >= 500) return 6;
    if (xp >= 250) return 5;
    if (xp >= 100) return 4;
    if (xp >= 50) return 3;
    if (xp >= 20) return 2;
    return 1;
  }

  String _badgeForLevel(int level) {
    const badges = ['', 'Pemula 🌱', 'Penjelajah 🗺️', 'Pencari 🔍',
      'Petualang ⚔️', 'Jagoan 🏅', 'Master 🎓', 'Ahli 💎',
      'Legenda 🌟', 'Grandmaster 👑', 'Dewa Kuis 🔥'];
    return level < badges.length ? badges[level] : 'Dewa Kuis 🔥';
  }
}

class _VSep extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 44, color: AppTheme.border);
}

// ─────────────────────────────────────────────────────────────
// BADGE CHIP
// ─────────────────────────────────────────────────────────────
class BadgeChip extends StatelessWidget {
  final String label;
  final Color color;
  const BadgeChip({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final dark = _darken(color, 0.16);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.30), width: 1.5),
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.22),
            blurRadius: 0, offset: const Offset(0, 1.5))],
      ),
      child: Text(label,
          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: dark)),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// MINI STAT — with emoji icon above
// ─────────────────────────────────────────────────────────────
class MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color? accent;
  final String? emoji;

  const MiniStat(
      {super.key, required this.label, required this.value, this.accent, this.emoji});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      if (emoji != null) ...[
        Text(emoji!, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 4),
      ],
      Text(value,
          style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: accent ?? AppTheme.textPrimary,
              letterSpacing: -0.5)),
      const SizedBox(height: 2),
      Text(label,
          style: const TextStyle(
              fontSize: 10.5, color: AppTheme.textHint, fontWeight: FontWeight.w600)),
    ]);
  }
}


// ─────────────────────────────────────────────────────────────
// QUIZ RESULT BUBBLE  — compact result card sent into chat
// ─────────────────────────────────────────────────────────────

class QuizResultBubble extends StatefulWidget {
  final String rawText;
  const QuizResultBubble({super.key, required this.rawText});

  static Map<String, dynamic>? tryParse(String text) {
    if (!text.startsWith('📊RESULT:')) return null;
    try {
      return jsonDecode(text.substring('📊RESULT:'.length)) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  @override
  State<QuizResultBubble> createState() => _QuizResultBubbleState();
}

class _QuizResultBubbleState extends State<QuizResultBubble>
    with SingleTickerProviderStateMixin {
  bool _expanded = false;
  late final AnimationController _ctrl;
  late final Animation<double> _expandAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 300));
    _expandAnim =
        CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _toggle() {
    HapticFeedback.selectionClick();
    setState(() => _expanded = !_expanded);
    _expanded ? _ctrl.forward() : _ctrl.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final data = QuizResultBubble.tryParse(widget.rawText);
    if (data == null) return const SizedBox.shrink();

    final question      = data['question']       as String? ?? '';
    final correctKey    = data['correct_key']    as String? ?? '';
    final correctText   = data['correct_text']   as String? ?? '';
    final category      = data['category']       as String? ?? '';
    final diffLabel     = data['difficulty']     as String? ?? '';
    final diffKey       = data['difficulty_key'] as String? ?? 'mudah';
    final correctPlayers = List<String>.from(data['correct_players'] as List? ?? []);
    final wrongPlayers   = List<String>.from(data['wrong_players']   as List? ?? []);
    final total          = correctPlayers.length + wrongPlayers.length;
    final accuracy       = total > 0 ? correctPlayers.length / total : 0.0;

    final (Color diffColor, String diffEmoji, Color diffDark) = switch (diffKey) {
      'sulit'  => (AppTheme.error,        '🔥', const Color(0xFFBE123C)),
      'sedang' => (AppTheme.warningAmber, '⚡', AppTheme.warningBrown),
      _        => (AppTheme.success,      '⭐', AppTheme.successMid),
    };

    // Accuracy-driven accent colour for the card
    final Color accentColor = accuracy >= 0.7
        ? AppTheme.success
        : accuracy > 0 ? AppTheme.warningAmber
        : AppTheme.textHint;
    final Color accentDark = _darken(accentColor, 0.14);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      child: GestureDetector(
        onTap: _toggle,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _expanded
                  ? accentColor.withValues(alpha: 0.35)
                  : AppTheme.border,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: _expanded
                    ? accentColor.withValues(alpha: 0.10)
                    : Colors.black.withValues(alpha: 0.04),
                blurRadius: _expanded ? 14 : 6,
                offset: const Offset(0, 3),
              ),
              BoxShadow(
                color: accentDark.withValues(alpha: _expanded ? 0.28 : 0.16),
                blurRadius: 0,
                offset: const Offset(0, 2.5),
              ),
            ],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            // ── COLLAPSED ROW ─────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
              child: Row(children: [

                // Left: accent bar + icon
                Container(
                  width: 4,
                  height: 44,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [accentColor, accentDark],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),

                // Icon box
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: accentColor.withValues(alpha: 0.22), width: 1.2),
                  ),
                  child: Center(
                    child: Text(
                      total == 0 ? '💤'
                          : accuracy >= 0.7 ? '🏆'
                          : accuracy >= 0.4 ? '📊'
                          : '📉',
                      style: const TextStyle(fontSize: 17),
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // Middle: category + score strip
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Category + diff chips
                        Wrap(spacing: 5, runSpacing: 4, children: [
                          if (category.isNotEmpty)
                            _MiniChip(label: category, color: AppTheme.primary),
                          _MiniChip(
                              label: '$diffEmoji $diffLabel', color: diffColor),
                        ]),
                        const SizedBox(height: 5),
                        // Score strip
                        Row(children: [
                          if (correctPlayers.isNotEmpty) ...[
                            _ScorePill(
                                count: correctPlayers.length,
                                correct: true),
                            const SizedBox(width: 5),
                          ],
                          if (wrongPlayers.isNotEmpty)
                            _ScorePill(
                                count: wrongPlayers.length,
                                correct: false),
                          if (total == 0)
                            Text('Tidak ada jawaban',
                                style: TextStyle(
                                    fontSize: 10.5,
                                    color: AppTheme.textHint.withValues(alpha: 0.7))),
                        ]),
                      ]),
                ),

                // Right: accuracy arc + chevron
                Column(mainAxisSize: MainAxisSize.min, children: [
                  if (total > 0)
                    _MiniArc(value: accuracy, color: accentColor),
                  const SizedBox(height: 4),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 260),
                    child: Icon(Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: _expanded
                            ? accentColor
                            : AppTheme.textMuted),
                  ),
                ]),
              ]),
            ),

            // ── EXPANDED DETAIL ───────────────────────────────
            SizeTransition(
              sizeFactor: _expandAnim,
              child: Column(children: [
                // Divider
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Container(
                    height: 1,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        accentColor.withValues(alpha: 0.0),
                        accentColor.withValues(alpha: 0.25),
                        accentColor.withValues(alpha: 0.0),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        // Question
                        if (question.isNotEmpty) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceSubtle,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: AppTheme.border, width: 1.2),
                            ),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primary.withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text('❓ SOAL',
                                        style: TextStyle(
                                            fontSize: 8.5,
                                            fontWeight: FontWeight.w900,
                                            color: AppTheme.primaryDark,
                                            letterSpacing: 0.9)),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(question,
                                      style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.textPrimary,
                                          height: 1.45)),
                                ]),
                          ),
                          const SizedBox(height: 8),
                        ],

                        // Correct answer
                        if (correctText.isNotEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 9),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [
                                Color(0xFFF0FDF4),
                                Color(0xFFDCFCE7),
                              ]),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: AppTheme.success.withValues(alpha: 0.35),
                                  width: 1.2),
                              boxShadow: [
                                BoxShadow(
                                    color:
                                    AppTheme.successMid.withValues(alpha: 0.30),
                                    blurRadius: 0,
                                    offset: const Offset(0, 2)),
                              ],
                            ),
                            child: Row(children: [
                              Container(
                                width: 24, height: 24,
                                decoration: BoxDecoration(
                                    color: AppTheme.success,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                          color: AppTheme.successMid
                                              .withValues(alpha: 0.45),
                                          blurRadius: 0,
                                          offset: const Offset(0, 2))
                                    ]),
                                child: const Center(
                                    child: Icon(Icons.check_rounded,
                                        color: Colors.white, size: 13)),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text('$correctKey. $correctText',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.successMid)),
                              ),
                            ]),
                          ),

                        // Players who answered
                        if (correctPlayers.isNotEmpty ||
                            wrongPlayers.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (correctPlayers.isNotEmpty)
                                Expanded(
                                  child: _PlayerGroup(
                                      players: correctPlayers,
                                      correct: true),
                                ),
                              if (correctPlayers.isNotEmpty &&
                                  wrongPlayers.isNotEmpty)
                                const SizedBox(width: 8),
                              if (wrongPlayers.isNotEmpty)
                                Expanded(
                                  child: _PlayerGroup(
                                      players: wrongPlayers,
                                      correct: false),
                                ),
                            ],
                          ),
                        ],
                      ]),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

// ─── mini helpers ────────────────────────────────────────────

class _MiniChip extends StatelessWidget {
  final String label;
  final Color color;
  const _MiniChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: color.withValues(alpha: 0.22), width: 1),
    ),
    child: Text(label,
        style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: _darken(color, 0.10))),
  );
}

class _ScorePill extends StatelessWidget {
  final int count;
  final bool correct;
  const _ScorePill({required this.count, required this.correct});

  @override
  Widget build(BuildContext context) {
    final color = correct ? AppTheme.success : AppTheme.error;
    final icon  = correct ? '✓' : '✗';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.28), width: 1),
      ),
      child: Text('$icon $count',
          style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: _darken(color, 0.12))),
    );
  }
}

// Mini arc — compact accuracy wheel (sekarang dengan Animasi Draw)
class _MiniArc extends StatelessWidget {
  final double value; // 0.0–1.0
  final Color color;
  const _MiniArc({required this.value, required this.color});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0.0, end: value),
    duration: const Duration(milliseconds: 1200),
    curve: Curves.easeOutCubic,
    builder: (context, animValue, _) => SizedBox(
      width: 30, height: 30,
      child: Stack(alignment: Alignment.center, children: [
        CustomPaint(
          size: const Size(30, 30),
          painter: _ArcPainter(value: animValue, color: color),
        ),
        Text('${(animValue * 100).toInt()}',
            style: TextStyle(
                fontSize: 8.5,
                fontWeight: FontWeight.w900,
                color: _darken(color, 0.12))),
      ]),
    ),
  );
}

class _ArcPainter extends CustomPainter {
  final double value;
  final Color color;
  const _ArcPainter({required this.value, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height / 2;
    final r = (size.width - 5) / 2;
    final track = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(Offset(cx, cy), r, track);
    if (value > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: r),
        -3.14159 / 2,
        2 * 3.14159 * value.clamp(0.0, 1.0),
        false, arc,
      );
    }
  }

  @override
  bool shouldRepaint(_ArcPainter o) => o.value != value;
}

class _PlayerGroup extends StatelessWidget {
  final List<String> players;
  final bool correct;
  const _PlayerGroup({required this.players, required this.correct});

  @override
  Widget build(BuildContext context) {
    final color = correct ? AppTheme.success : AppTheme.error;
    final dark  = _darken(color, 0.12);
    final label = correct ? '✓ Benar' : '✗ Salah';

    return Container(
      padding: const EdgeInsets.fromLTRB(9, 8, 9, 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: color.withValues(alpha: 0.20), width: 1.2),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
                color: dark.withValues(alpha: 0.70))),
        const SizedBox(height: 5),
        Wrap(spacing: 4, runSpacing: 4, children: players.map((name) =>
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: color.withValues(alpha: 0.25), width: 1),
              ),
              child: Text(name,
                  style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: dark),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1),
            )
        ).toList()),
      ]),
    );
  }
}