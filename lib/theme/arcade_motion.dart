import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Share one clock across the scene. Only painters and floating ornaments listen.
class ArcadeMotion extends StatefulWidget {
  const ArcadeMotion({super.key, required this.child});
  final Widget child;
  static Animation<double> clock(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_MotionScope>()?.clock ??
      const AlwaysStoppedAnimation(0);
  static VoidCallback? toggle(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_MotionScope>()?.toggle;

  @override
  State<ArcadeMotion> createState() => _ArcadeMotionState();
}

class _ArcadeMotionState extends State<ArcadeMotion>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );
  bool _paused = false;
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final reduced = media.disableAnimations || _paused;
    if (reduced) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
    return MediaQuery(
      data: media.copyWith(disableAnimations: reduced),
      child: _MotionScope(
        clock: reduced ? const AlwaysStoppedAnimation(0) : _controller,
        toggle: media.disableAnimations
            ? null
            : () => setState(() => _paused = !_paused),
        child: widget.child,
      ),
    );
  }
}

class _MotionScope extends InheritedWidget {
  const _MotionScope({
    required this.clock,
    required this.toggle,
    required super.child,
  });
  final Animation<double> clock;
  final VoidCallback? toggle;
  @override
  bool updateShouldNotify(_MotionScope old) =>
      clock != old.clock || (toggle == null) != (old.toggle == null);
}

class Hovering extends StatelessWidget {
  const Hovering({super.key, required this.child, this.distance = 6});
  final Widget child;
  final double distance;
  @override
  Widget build(BuildContext context) {
    final clock = ArcadeMotion.clock(context);
    return AnimatedBuilder(
      animation: clock,
      child: RepaintBoundary(child: child),
      builder: (_, art) => Transform.translate(
        offset: Offset(0, math.sin(clock.value * 6 * math.pi) * distance),
        child: Transform.rotate(
          angle: math.sin(clock.value * 4 * math.pi) * .027,
          child: art,
        ),
      ),
    );
  }
}

/// Pointer and touch feedback independent of the action's InkWell.
class ArcadePress extends StatefulWidget {
  const ArcadePress({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;
  @override
  State<ArcadePress> createState() => _ArcadePressState();
}

class _ArcadePressState extends State<ArcadePress> {
  bool hover = false, down = false;
  @override
  Widget build(BuildContext context) {
    final pressed = widget.enabled && down;
    final raised = widget.enabled && hover;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: pressed ? 65 : 145);
    return MouseRegion(
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() {
        hover = false;
        down = false;
      }),
      child: Listener(
        onPointerDown: (_) => setState(() => down = true),
        onPointerCancel: (_) => setState(() => down = false),
        onPointerUp: (_) => setState(() => down = false),
        child: AnimatedSlide(
          duration: duration,
          offset: Offset(
            0,
            pressed
                ? 0.04
                : raised
                ? -.03
                : 0,
          ),
          child: AnimatedScale(
            duration: duration,
            scale: pressed
                ? 0.964
                : raised
                ? 1.012
                : 1,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class Celebration extends StatelessWidget {
  const Celebration({super.key});
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 1150),
          tween: Tween(begin: 0, end: 1),
          builder: (_, t, _) =>
              CustomPaint(painter: _Confetti(t), size: Size.infinite),
        ),
      ),
    );
  }
}

class _Confetti extends CustomPainter {
  _Confetti(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    if (t >= 1) return;
    final p = Paint();
    final rnd = math.Random(21);
    const colors = [
      Color(0xffffd74d),
      Color(0xff61f2c4),
      Color(0xfffe709e),
      Color(0xff8c74ff),
      Color(0xff74e3ff),
    ];
    for (int i = 0; i < 64; i++) {
      final direction = i.isEven ? 1 : -1;
      final x =
          size.width * (direction == 1 ? 0.03 : .97) +
          direction * t * (.08 + rnd.nextDouble() * .66) * size.width;
      final y =
          size.height * (.69 - (1 + rnd.nextDouble() * 1.8) * t + 2.15 * t * t);
      p.color = colors[i % colors.length].withValues(
        alpha: (1 - t * t).clamp(0, 1),
      );
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rnd.nextDouble() * 6 + t * 10);
      if (i % 4 == 0) {
        canvas.drawCircle(Offset.zero, 3, p);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: 5, height: 11),
            const Radius.circular(1.4),
          ),
          p,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Confetti old) => old.t != t;
}
