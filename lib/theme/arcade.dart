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
      child,
    ],
  );
}

// Draw once per viewport, with stable stars across rebuilds.
class _SkyPainter extends CustomPainter {
  const _SkyPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final paint = Paint();
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xff111339),
            Color(0xff352476),
            Color(0xff6446b5),
            Color(0xffed87b4),
          ],
          stops: [0, .52, .83, 1],
        ).createShader(bounds),
    );
    final random = math.Random(73);
    for (int i = 0; i < w * h / 3200; i++) {
      final x = random.nextDouble() * w, y = random.nextDouble() * h;
      paint.color = Colors.white.withValues(
        alpha: .18 + random.nextDouble() * .62,
      );
      if (i % 11 == 0) {
        canvas.drawPath(
          Path()
            ..moveTo(x, y - 5)
            ..lineTo(x + 1, y - 1)
            ..lineTo(x + 4, y)
            ..lineTo(x + 1, y + 1)
            ..lineTo(x, y + 5)
            ..lineTo(x - 1, y + 1)
            ..lineTo(x - 4, y)
            ..lineTo(x - 1, y - 1)
            ..close(),
          paint,
        );
      } else {
        canvas.drawCircle(Offset(x, y), random.nextDouble() * 1.2 + .45, paint);
      }
    }
    for (final p in [
      Offset(w * .16, h * .23),
      Offset(w * .83, h * .14),
      Offset(w * .71, h * .68),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(p.dx, p.dy)
          ..relativeLineTo(104, -50)
          ..relativeLineTo(-101, 53)
          ..close(),
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xaaccfaff), Colors.transparent],
          ).createShader(p & const Size(104, 1)),
      );
    }
    for (int layer = 0; layer < 3; layer++) {
      paint.color = const [
        Color(0xff543d9a),
        Color(0xff33276e),
        Color(0xff191843),
      ][layer];
      final path = Path()..moveTo(0, h);
      for (double x = 0; x < w + 12; x += 12) {
        final y =
            h * (.82 + .059 * layer + .051 * math.sin(x / w * math.pi)) +
            math.sin(x / 83 + layer * 2) * 13;
        path.lineTo(x, y);
        if (layer > 0) {
          final tree = (random.nextDouble() * 34 + 10) * layer;
          canvas.drawPath(
            Path()
              ..moveTo(x - 12, y + 7)
              ..lineTo(x, y - tree)
              ..lineTo(x + 12, y + 7)
              ..close(),
            paint,
          );
        }
      }
      canvas.drawPath(
        path
          ..lineTo(w, h)
          ..close(),
        paint,
      );
    }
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
  const FoxHero({super.key, required this.height});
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
          tween: Tween(begin: .82, end: 1),
          duration: const Duration(milliseconds: 580),
          curve: Curves.easeOutBack,
          builder: (_, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: Image.asset(
            'assets/char/fox-terbangjatuhsenang.webp',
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
