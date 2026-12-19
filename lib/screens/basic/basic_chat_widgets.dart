// lib/screens/basic/basic_chat_widgets.dart
//
// Komponen khusus kuis biasa. Chat dipakai juga di arena turnamen.

import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

export '../../widgets/arena_chat.dart';
import '../shared/quiz_constants.dart';
import 'package:guessinchat/app_theme.dart';
import 'package:guessinchat/theme/war_diary_theme.dart';

import 'package:guessinchat/widgets/game_art.dart';

// ─────────────────────────────────────────────────────────────
// HELPERS
// ─────────────────────────────────────────────────────────────
Color _darken(Color c, [double amt = 0.18]) =>
    HSLColor.fromColor(c)
        .withLightness((HSLColor.fromColor(c).lightness - amt).clamp(0.0, 1.0))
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
              borderRadius: BorderRadius.circular(18),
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
            child: EmojiText(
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
              EmojiText('🏆', style: TextStyle(fontSize: 11)),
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
                borderRadius: BorderRadius.circular(14)),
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
                      borderRadius: BorderRadius.circular(14),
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
        'sulit'  => WD.brickDark,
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
        color: _isPanic
            ? const Color(0xFFFFE2EB)
            : _isUrgent
            ? WD.paperDark
            : WD.paperLight,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: _isPanic || _isUrgent ? color : WD.edge,
          width: _isPanic ? 2.0 : 1.4,
        ),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        EmojiText(_emoji, style: TextStyle(fontSize: _isPanic ? 15 : 12)),
        const SizedBox(width: 5),
        // Progress bar
        SizedBox(
          width: _isPanic ? 28 : 34,
          height: _isPanic ? 6 : 5,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(1),
            child: LinearProgressIndicator(
              value: fraction,
              backgroundColor: WD.paperDark,
              valueColor: AlwaysStoppedAnimation(color),
              minHeight: _isPanic ? 6 : 5,
            ),
          ),
        ),
        const SizedBox(width: 6),
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 150),
          style: WD.heading(
            color: _isPanic || _isUrgent ? color : WD.ink,
            weight: FontWeight.w700,
            size: _isPanic ? 20 : _isUrgent ? 17 : 16,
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
        ? ('🌋', WD.brickDark, const Color(0xFF8B153E), 'INFERNO')
        : widget.streak >= 4
        ? ('🔥', WD.brickDark, const Color(0xFF8B153E), 'ON FIRE')
        : widget.streak == 3
        ? ('💥', AppTheme.orange, const Color(0xFF8A4620), 'HOT')
        : ('✨', AppTheme.warningAmber, AppTheme.warningBrown, 'STREAK');

    return AnimatedBuilder(
      animation: _wobble,
      builder: (context, child) => Transform.rotate(
        angle: (_wobble.value - 0.5) * 0.06,
        child: child,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: WD.paperLight,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: c1, width: 2),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          EmojiText(emoji, style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 4),
          Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('×${widget.multiplierText}',
                style: WD.heading(size: 16, color: c2, weight: FontWeight.w700)),
            EmojiText(label,
                style: WD.typed(size: 8.5, color: c1)),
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
      'sulit' => (WD.brickDark, const Color(0xFF8B153E), '🔥', 'HARD'),
      'sedang' => (AppTheme.orange, const Color(0xFF8A4620), '⚡', 'MED'),
      _ => (WD.sageDark, AppTheme.successMid, '⭐', 'EASY'),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: WD.paperLight,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: c1, width: 1.5),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        EmojiText(emoji, style: const TextStyle(fontSize: 12)),
        const SizedBox(width: 5),
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text('+$point poin',
              style: WD.heading(size: 15, color: c2, weight: FontWeight.w700)),
          EmojiText(label, style: WD.typed(size: 8.5, color: c1)),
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
                final isSelected = widget.myChosenKey == widget.optionKey;
                final isCorrectAnswer = widget.optionKey == widget.correctKey;

                final isCorrectShown = widget.isClosed && isCorrectAnswer;
                final isWrongShown = widget.isClosed && isSelected && !isCorrectAnswer;
                final flashVal = isWrongShown ? sin(_wrongShakeCtrl.value * pi) : 0.0;

                Color bgColor;
                Color borderColor;
                Color textColor = WD.text;
                Color chipColor;
                Widget? trailingWidget;
                List<BoxShadow> shadows = [];

                if (isCorrectShown) {
                  bgColor = const Color(0xFFCEF8EB);
                  borderColor = WD.sageDark;
                  chipColor = WD.sageDark;
                  trailingWidget = const AppIcon(Icons.check_circle_outline_rounded,
                      color: WD.sageDark, size: 26);
                } else if (isWrongShown) {
                  bgColor = Color.lerp(const Color(0xFFFFE2EB), const Color(0xFFE8C4BA), flashVal)!;
                  borderColor = WD.brickDark;
                  textColor = AppTheme.errorDark;
                  chipColor = WD.brickDark;
                  trailingWidget = AppIcon(Icons.highlight_off_rounded,
                      color: WD.brickDark, size: 26 + flashVal * 4);
                } else if (widget.isClosed || (widget.hasAnswered && !isSelected)) {
                  bgColor = WD.paperDark.withValues(alpha: 0.55);
                  borderColor = WD.edge.withValues(alpha: 0.6);
                  textColor = WD.textMuted;
                  chipColor = WD.textMuted;
                } else if (widget.hasAnswered && isSelected) {
                  // Jawaban terkirim, menunggu hasil: tinta navy
                  bgColor = WD.paperLight;
                  borderColor = WD.ink;
                  chipColor = WD.ink;
                  trailingWidget = const AppIcon(Icons.edit_outlined, color: WD.ink, size: 22);
                } else {
                  bgColor = WD.paperLight;
                  borderColor = WD.edge;
                  chipColor = WD.ink;
                }

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.only(bottom: 10),
                  constraints: const BoxConstraints(minHeight: 52),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                        color: borderColor,
                        width: isSelected || isCorrectShown ? 2.0 : 1.2),
                    boxShadow: shadows,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(children: [
                      // Chip huruf: lingkaran bergaris seperti KeyHint (A)
                      Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: chipColor, width: 2),
                        ),
                        child: Text(widget.optionKey,
                            style: WD.heading(size: 16, color: chipColor, weight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: EmojiText(widget.label,
                            style: WD.typed(size: 13.5, color: textColor)
                                .copyWith(decoration: TextDecoration.none)),
                      ),
                      if (trailingWidget != null) ...[
                        const SizedBox(width: 8),
                        trailingWidget,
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
    final color = widget.isReturn ? WD.ink : WD.sageDark;

    // Telegram masuk: strip kertas dengan cap di kanan
    return SlideTransition(
      position: _slide,
      child: FadeTransition(
        opacity: _fade,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: WD.paperLight,
            border: Border(bottom: BorderSide(color: WD.edge, width: 1.5)),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 8, offset: const Offset(0, 3)),
            ],
          ),
          child: Row(children: [
            Container(
              width: 34, height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 2),
              ),
              child: EmojiText(widget.isReturn ? '👋' : '🎖️',
                  style: const TextStyle(fontSize: 16)),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: RichText(
                text: TextSpan(
                  style: WD.typed(size: 13.5),
                  children: [
                    TextSpan(text: widget.name,
                        style: WD.heading(size: 17, color: WD.ink, weight: FontWeight.w700)),
                    TextSpan(
                      text: widget.isReturn ? ' kembali ke arena.' : ' bergabung ke arena.',
                      style: WD.typed(size: 13, color: WD.textMuted),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                border: Border.all(color: color, width: 2),
                borderRadius: BorderRadius.circular(2),
              ),
              child: Transform.rotate(
                angle: -0.06,
                child: Text(widget.isReturn ? 'KEMBALI' : 'BARU',
                    style: WD.heading(size: 14, color: color, weight: FontWeight.w700)),
              ),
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
              borderRadius: BorderRadius.circular(13),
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
      child: EmojiText(label,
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
        EmojiText(emoji!, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 4),
      ],
      Text(value,
          style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: accent ?? AppTheme.textPrimary,
              letterSpacing: -0.5)),
      const SizedBox(height: 2),
      EmojiText(label,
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
      'sulit'  => (WD.brickDark,        '🔥', const Color(0xFF8B153E)),
      'sedang' => (AppTheme.warningAmber, '⚡', AppTheme.warningBrown),
      _        => (WD.sageDark,      '⭐', AppTheme.successMid),
    };

    // Accuracy-driven accent colour for the card
    final Color accentColor = accuracy >= 0.7
        ? WD.sageDark
        : accuracy > 0 ? AppTheme.warningAmber
        : WD.textMuted;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      child: GestureDetector(
        onTap: _toggle,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          decoration: BoxDecoration(
            color: WD.paperLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _expanded ? accentColor : WD.edge,
              width: _expanded ? 1.8 : 1.3,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 5,
                offset: const Offset(0, 2),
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
                  color: accentColor,
                ),

                // Icon: lingkaran bergaris
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: accentColor, width: 1.8),
                  ),
                  child: Center(
                    child: EmojiText(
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
                    child: AppIcon(Icons.keyboard_arrow_down_rounded,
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
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: DottedDivider(),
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
                              color: WD.paperDark.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(color: WD.edge, width: 1),
                            ),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('SOAL',
                                      style: WD.heading(
                                          size: 13,
                                          color: WD.ink,
                                          weight: FontWeight.w700)),
                                  const SizedBox(height: 4),
                                  Text(question,
                                      style: WD.typed(size: 12)),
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
                              color: const Color(0xFFCEF8EB),
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(color: WD.sageDark, width: 1.6),
                            ),
                            child: Row(children: [
                              const AppIcon(Icons.check_circle_outline_rounded,
                                  color: WD.sageDark, size: 22),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text('$correctKey. $correctText',
                                    style: WD.typed(size: 12.5, color: AppTheme.successMid)
                                        .copyWith(fontWeight: FontWeight.w700)),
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
      borderRadius: BorderRadius.circular(2),
      border: Border.all(color: color, width: 1.2),
    ),
    child: EmojiText(label,
        style: WD.typed(size: 10.5, color: _darken(color, 0.10))),
  );
}

class _ScorePill extends StatelessWidget {
  final int count;
  final bool correct;
  const _ScorePill({required this.count, required this.correct});

  @override
  Widget build(BuildContext context) {
    final color = correct ? WD.sageDark : WD.brickDark;
    final icon  = correct ? '✓' : '✗';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: correct ? const Color(0xFFCEF8EB) : const Color(0xFFFFE2EB),
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: color, width: 1.2),
      ),
      child: Text('$icon $count',
          style: WD.heading(size: 14, color: _darken(color, 0.10), weight: FontWeight.w700)),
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
            style: WD.heading(size: 12, color: _darken(color, 0.10), weight: FontWeight.w700)),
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
      ..color = WD.paperDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.butt;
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
    final color = correct ? WD.sageDark : WD.brickDark;
    final dark  = _darken(color, 0.12);
    final label = correct ? '✓ Benar' : '✗ Salah';

    return Container(
      padding: const EdgeInsets.fromLTRB(9, 8, 9, 9),
      decoration: BoxDecoration(
        color: WD.paperDark.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.7), width: 1.2),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        EmojiText(label,
            style: WD.heading(size: 14, color: dark, weight: FontWeight.w700)),
        const SizedBox(height: 5),
        Wrap(spacing: 4, runSpacing: 4, children: players.map((name) =>
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: WD.paperLight,
                borderRadius: BorderRadius.circular(2),
                border: Border.all(color: WD.edge, width: 1),
              ),
              child: Text(name,
                  style: WD.typed(size: 10.5, color: WD.text),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1),
            )
        ).toList()),
      ]),
    );
  }
}