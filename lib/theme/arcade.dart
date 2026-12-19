import 'dart:ui' as ui;
import 'arcade_motion.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';

abstract class Arcade {
  static const night = Color(0xff171538);
  static const plum = Color(0xff29245c);
  static const violet = Color(0xff6345e5);
  static const gold = Color(0xffffd452);
  static const mint = Color(0xff65efcd);
  static const ice = Color(0xffdedbff);
  static const ink = Color(0xff201d49);

  static TextStyle title(double size, [Color color = Colors.white]) =>
      TextStyle(
        fontFamily: 'Barlow',
        fontSize: size,
        color: color,
        fontWeight: FontWeight.w900,
        height: 1.12,
      );

  static const edge = Color(0xff7263c4);
  static const deep = Color(0xff16113d);
  static const lilac = Color(0xffb8abff);
  static const coral = Color(0xffff94b3);

  static BoxDecoration stage({
    double radius = 22,
    Color top = const Color(0xff39317e),
    Color bottom = const Color(0xff21194f),
    Color rim = edge,
    double depth = 4,
  }) => BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [top, bottom],
    ),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: rim, width: 1.4),
    boxShadow: [
      if (depth > 0)
        BoxShadow(color: const Color(0x99100a31), offset: Offset(0, depth)),
    ],
  );

  static BoxDecoration panel({
    Color color = Colors.white,
    double radius = 22,
  }) => BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: const Color(0x28a89aff), width: 1.5),
    boxShadow: const [
      BoxShadow(color: Color(0x26120d38), offset: Offset(0, 5), blurRadius: 14),
    ],
  );
}

class Sky extends StatelessWidget {
  const Sky({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      const Positioned.fill(
        child: RepaintBoundary(child: CustomPaint(painter: _SkyPainter())),
      ),
      Positioned.fill(
        child: RepaintBoundary(
          child: CustomPaint(painter: _Stardust(ArcadeMotion.clock(context))),
        ),
      ),
      child,
    ],
  );
}

void _spark(Canvas canvas, Offset c, double r, Color color) {
  canvas.drawPath(
    Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + r * .11, c.dy - r * .1, c.dx + r * .8, c.dy)
      ..quadraticBezierTo(c.dx + r * .11, c.dy + r * .1, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - r * .11, c.dy + r * .1, c.dx - r * .8, c.dy)
      ..quadraticBezierTo(c.dx - r * .11, c.dy - r * .1, c.dx, c.dy - r)
      ..close(),
    Paint()..color = color,
  );
}

class _Stardust extends CustomPainter {
  _Stardust(this.clock) : super(repaint: clock);
  final Animation<double> clock;
  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value, w = size.width, h = size.height;
    final p = Paint();
    for (int i = 0; i < 32; i++) {
      final phase = i * 37 + math.pi * 2 * t;
      final v = .5 + .5 * math.sin(phase * 3);
      final c = Offset(
        w * ((i * .618 + .11) % 1) + 6 * math.cos(phase),
        h * ((i * .391 + .08) % 1) + 10 * math.sin(phase),
      );
      if (i % 3 == 0) {
        _spark(
          canvas,
          c,
          3 + 5 * v,
          Colors.white.withValues(alpha: .2 + .77 * v),
        );
      } else {
        canvas.drawCircle(
          c,
          1.2 + v * 1.6,
          p
            ..color = (i.isEven ? Arcade.mint : Arcade.gold).withValues(
              alpha: .3 + v * .62,
            ),
        );
      }
    }
    for (int i = 0; i < 3; i++) {
      final u = (t * 2 + i / 3) % 1;
      if (u > .26) continue;
      final head = Offset(
        w * (.33 + i * .36) - u * w * .78,
        h * (.02 + i * .15) + u * h * .8,
      );
      final tail = head + Offset(w * .17, -h * .17);
      final light = Colors.white.withValues(
        alpha: math.sin(u / .26 * math.pi) * .95,
      );
      canvas.drawLine(
        head,
        tail,
        Paint()
          ..strokeWidth = 2
          ..shader = ui.Gradient.linear(head, tail, [
            light,
            Colors.transparent,
          ]),
      );
      _spark(canvas, head, 4, light);
    }
  }

  @override
  bool shouldRepaint(_Stardust old) => old.clock != clock;
}

class _SkyPainter extends CustomPainter {
  const _SkyPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    if (size.isEmpty) return;
    final p = Paint();
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xff0b103a),
            Color(0xff30217b),
            Color(0xff764bd8),
            Color(0xffff88ad),
          ],
          stops: [0, .44, .76, 1],
        ).createShader(bounds),
    );
    void glow(double x, double y, double radius, Color color) {
      final center = Offset(w * x, h * y);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = ui.Gradient.radial(center, radius, [
            color,
            color.withAlpha(0),
          ]),
      );
    }

    glow(.04, .42, w * .49, const Color(0x544385ff));
    glow(.86, .7, w * .48, const Color(0x62ed56ac));
    final random = math.Random(73);
    for (int i = 0; i < math.min(w * h / 2450, 680); i++) {
      final at = Offset(random.nextDouble() * w, random.nextDouble() * h);
      p.color = Colors.white.withValues(alpha: .15 + random.nextDouble() * .62);
      if (i % 14 == 0) {
        _spark(canvas, at, 5, p.color);
      } else {
        canvas.drawCircle(at, random.nextDouble() * 1.2 + .45, p);
      }
    }
    final r = math.min(w * .084, h * .071);
    _planet(canvas, Offset(w * .94, h * .143), r, true);
    _planet(canvas, Offset(w * .048, h * .56), r * .84, false);

    // Layered ridges and a forest silhouette frame the play field.
    for (int i = 0; i < 4; i++) {
      final path = Path()..moveTo(0, h);
      final base = h * (.79 + i * .054);
      for (double x = 0; x <= w + 12; x += 10) {
        final y =
            base +
            h *
                (.07 * math.sin(x / w * math.pi) +
                    .022 * math.sin(x / 75 + i * 4)) -
            random.nextDouble() * 4;
        path.lineTo(x, y);
        if (i >= 2) {
          final tree = (.013 + random.nextDouble() * .052) * h;
          for (int j = 0; j < 3; j++) {
            final width = tree * (.13 + j * .05);
            path
              ..lineTo(x - width, y - tree * (.58 - .32 * j))
              ..lineTo(x, y - tree * (1 - .27 * j))
              ..lineTo(x + width, y - tree * (.58 - .32 * j));
          }
        }
      }
      canvas.drawPath(
        path
          ..lineTo(w, h)
          ..close(),
        p
          ..color = const [
            Color(0x4c5d39bb),
            Color(0xff6139a5),
            Color(0xff382874),
            Color(0xff171641),
          ][i],
      );
    }
  }

  void _planet(Canvas c, Offset at, double r, bool ring) {
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(ring ? -.36 : .45);
    final orbit = Rect.fromCenter(
      center: Offset.zero,
      width: 3.42 * r,
      height: r * .84,
    );
    final band = Paint()
      ..color = const Color(0xffefabff)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * .108;
    if (ring) c.drawOval(orbit, band);
    c.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(-r * .5, -r),
          Offset(r * .5, r),
          ring
              ? const [Color(0xffffbc88), Color(0xffec6cb1), Color(0xff7539ab)]
              : const [Color(0xff63dae9), Color(0xff4773cf), Color(0xff252173)],
          const [0, .52, 1],
        ),
    );
    c.save();
    c.clipPath(
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r)),
    );
    for (final k in [-.66, -.4, .23, .58]) {
      c.drawLine(
        Offset(-r, r * k),
        Offset(r, r * k),
        Paint()
          ..strokeWidth = r * (k < 0 ? 0.14 : .24)
          ..color = const Color(0x23ffefff),
      );
    }
    c.restore();
    if (ring) {
      c.drawArc(orbit, 0, math.pi, false, band);
      c.drawArc(
        orbit.inflate(r * .13),
        0,
        math.pi,
        false,
        band..strokeWidth = 1.2,
      );
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_SkyPainter oldDelegate) => false;
}

class GameLogo extends StatelessWidget {
  const GameLogo({super.key, this.size = 48});
  final double size;
  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text.rich(
      const TextSpan(
        children: [
          TextSpan(text: 'Guess'),
          TextSpan(
            text: 'In',
            style: TextStyle(color: Arcade.gold),
          ),
          TextSpan(text: 'Chat'),
        ],
      ),
      style: Arcade.title(size).copyWith(
        letterSpacing: -size * .045,
        fontStyle: FontStyle.italic,
        shadows: [
          Shadow(
            color: const Color(0xff121031),
            offset: Offset(0, size * .065),
          ),
        ],
      ),
    ),
  );
}

class FoxHero extends StatelessWidget {
  const FoxHero({
    super.key,
    required this.height,
    this.pose = "terbangjatuhsenang",
  });
  final String pose;
  final double height;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: height * 1.45,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: height * .91,
          height: height * .91,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xffffec95), Color(0xffff925f)],
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x4affb54c),
                blurRadius: 55,
                spreadRadius: 7,
              ),
            ],
          ),
        ),
        Transform.rotate(
          angle: -.28,
          child: Container(
            width: height * 1.32,
            height: height * .4,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(height),
              border: Border.all(color: const Color(0xbfffeeb9), width: 2),
            ),
          ),
        ),
        TweenAnimationBuilder<double>(
          key: ValueKey(pose),
          tween: Tween(
            begin: MediaQuery.disableAnimationsOf(context) ? 1 : .82,
            end: 1,
          ),
          duration: const Duration(milliseconds: 580),
          curve: Curves.easeOutBack,
          builder: (_, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: Image.asset(
            'assets/char/fox-$pose.webp',
            height: height,
            excludeFromSemantics: true,
          ),
        ),
        for (final side in [-1, 1])
          Align(
            alignment: Alignment(side * .91, -side * .48),
            child: Transform.rotate(
              angle: side * .22,
              child: Container(
                alignment: Alignment.center,
                width: height * .215,
                height: height * .215,
                decoration: BoxDecoration(
                  color: side == 1 ? Arcade.mint : Arcade.gold,
                  borderRadius: BorderRadius.circular(height * .062),
                  boxShadow: const [
                    BoxShadow(color: Arcade.night, offset: Offset(0, 4)),
                  ],
                ),
                child: ExcludeSemantics(
                  child: Text(
                    side == 1 ? '!' : '?',
                    style: Arcade.title(height * .15, Arcade.ink),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// A small starburst behind an award, avatar or mascot.
class StarAura extends StatelessWidget {
  const StarAura({super.key, required this.child, this.tint = Arcade.gold});
  final Widget child;
  final Color tint;
  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _Rays(tint, ArcadeMotion.clock(context)),
      child: child,
    ),
  );
}

class _Rays extends CustomPainter {
  _Rays(this.tint, this.clock) : super(repaint: clock);
  final Color tint;
  final Animation<double> clock;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.shortestSide * .56;
    if (r == 0) return;
    final rect = Rect.fromCircle(center: c, radius: r);
    final p = Paint()
      ..shader = RadialGradient(
        colors: [tint.withValues(alpha: .6), tint.withValues(alpha: 0)],
      ).createShader(rect);
    canvas.drawCircle(c, r, p);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(clock.value * math.pi * 2);
    p.shader = RadialGradient(
      colors: [tint.withValues(alpha: .56), tint.withValues(alpha: 0)],
    ).createShader(Rect.fromCircle(center: Offset.zero, radius: r));
    for (int i = 0; i < 14; i++) {
      canvas.drawPath(
        Path()
          ..lineTo(-r * .12, -r)
          ..lineTo(r * .12, -r)
          ..close(),
        p,
      );
      canvas.rotate(math.pi / 7);
    }
    canvas.restore();
    for (int i = 0; i < 4; i++) {
      final a = i * math.pi / 2 + .58;
      _spark(
        canvas,
        c + Offset(math.cos(a), math.sin(a)) * r * .85,
        r * (.08 + .045 * math.sin(clock.value * math.pi * 6 + i * 2)),
        i.isEven ? tint : Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(_Rays old) => old.tint != tint || old.clock != clock;
}
