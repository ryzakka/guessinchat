import 'package:flutter/material.dart';
import 'game_art.dart';

/// Single emoji IDs keep avatars legible on older clients. These are separate
/// from the classic picker, so existing choices keep their original artwork.
enum Crew {
  mika('🐱', 'Mika', 'Kucing bulan', 0xffb29aff, 0xff7650dd),
  raka('🐲', 'Raka', 'Naga komet', 0xff76ffe0, 0xff11a4aa),
  piko('🤖', 'Piko', 'Robot orbit', 0xffeafaff, 0xff74adff),
  mochi('🐹', 'Mochi', 'Hamster stroberi', 0xffffc58b, 0xffff776c),
  kiko('🐥', 'Kiko', 'Pilot surya', 0xffffef79, 0xffffa024),
  lumi('👻', 'Lumi', 'Hantu nebula', 0xffffffff, 0xffbbaaff),
  zumi('👽', 'Zumi', 'Alien tunas', 0xffdbff70, 0xff5ddd83),
  boba('🐶', 'Boba', 'Anjing penjelajah', 0xffffefce, 0xffffbb72);

  const Crew(this.id, this.name, this.role, this.top, this.base);
  final String id, name, role;
  final int top, base;

  static Crew? find(String id) {
    for (final member in values) {
      if (member.id == id) return member;
    }
    return null;
  }
}

class PlayerPortrait extends StatelessWidget {
  const PlayerPortrait(this.id, {super.key, required this.size});
  final String id;
  final double size;
  @override
  Widget build(BuildContext context) {
    final crew = Crew.find(id);
    if (crew == null) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: EmojiArt(
          id,
          size: size * .57,
          style: TextStyle(
            color: Colors.white,
            fontSize: size * .52,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
    }
    return Semantics(
      label: crew.name,
      image: true,
      child: CustomPaint(size: Size.square(size), painter: _Portrait(crew)),
    );
  }
}

/// Artwork in a 100×100 view box, drawn at the target resolution even for
/// the small player stacks. No external fonts or network images required.
class _Portrait extends CustomPainter {
  const _Portrait(this.crew);
  final Crew crew;
  static const ink = 0xff221641,
      milk = 0xfffff8e5,
      white = 0xffffffff,
      pink = 0xffff7796,
      gold = 0xffffd856,
      teal = 0xff56ffe3;
  @override
  bool shouldRepaint(_Portrait oldDelegate) => oldDelegate.crew != crew;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    void draw(Path shape, int color, {int? shade, double line = 2.8}) {
      final brush = Paint()..color = Color(color);
      if (shade != null) {
        brush.shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(color), Color(shade)],
        ).createShader(shape.getBounds());
      }
      canvas.drawPath(shape, brush);
      if (line > 0) {
        canvas.drawPath(
          shape,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = line
            ..strokeJoin = StrokeJoin.round
            ..color = const Color(ink),
        );
      }
    }

    void oval(
      double x,
      double y,
      double w,
      double h,
      int c, {
      double line = 0,
      int? shade,
    }) {
      draw(
        Path()
          ..addOval(Rect.fromCenter(center: Offset(x, y), width: w, height: h)),
        c,
        line: line,
        shade: shade,
      );
    }

    void stroke(Path path, int c, double w) => canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..color = Color(c)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    void pair(VoidCallback half) {
      half();
      canvas.save();
      canvas.translate(100, 0);
      canvas.scale(-1, 1);
      half();
      canvas.restore();
    }

    void star(double x, double y, double r, int c) {
      canvas.save();
      canvas.translate(x, y);
      canvas.scale(r);
      draw(
        Path()
          ..moveTo(0, -1.2)
          ..lineTo(.32, -.32)
          ..lineTo(1, 0)
          ..lineTo(.32, .32)
          ..lineTo(0, 1.2)
          ..lineTo(-.32, .32)
          ..lineTo(-1, 0)
          ..lineTo(-.32, -.32)
          ..close(),
        c,
        line: 0,
      );
      canvas.restore();
    }

    void box(
      double x,
      double y,
      double w,
      double h,
      double radius,
      int color, {
      int? shade,
      double line = 2.8,
    }) => draw(
      Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h),
          Radius.circular(radius),
        ),
      ),
      color,
      shade: shade,
      line: line,
    );
    final top = crew.top, base = crew.base;
    // Suit and collar.
    oval(50, 85, 49, 23, 0xff7268ff, shade: 0xff3f2999, line: 3);
    box(33, 78, 34, 12, 6, 0xffd0eaff, shade: 0xff789ef1);
    star(50, 88, 6, gold);
    switch (crew) {
      case Crew.mika:
        pair(() {
          draw(
            Path()
              ..moveTo(16, 48)
              ..quadraticBezierTo(8, 4, 17, 10)
              ..lineTo(43, 27)
              ..close(),
            top,
            shade: base,
          );
          draw(
            Path()
              ..moveTo(20, 36)
              ..lineTo(18, 18)
              ..lineTo(34, 31)
              ..close(),
            pink,
            line: 0,
          );
        });
      case Crew.raka:
        pair(() {
          draw(
            Path()
              ..moveTo(28, 33)
              ..quadraticBezierTo(11, 25, 20, 8)
              ..quadraticBezierTo(22, 17, 36, 20)
              ..lineTo(40, 33)
              ..close(),
            milk,
            shade: gold,
          );
          draw(
            Path()
              ..moveTo(24, 38)
              ..lineTo(4, 29)
              ..lineTo(10, 46)
              ..lineTo(5, 50)
              ..lineTo(23, 61)
              ..close(),
            teal,
            shade: 0xff089f99,
          );
        });
        draw(
          Path()
            ..moveTo(38, 25)
            ..lineTo(49, 6)
            ..lineTo(60, 25)
            ..close(),
          gold,
        );
      case Crew.mochi:
        pair(() {
          oval(23, 31, 30, 32, top, line: 3);
          oval(23, 31, 18, 20, pink);
        });
      case Crew.zumi:
        pair(() {
          stroke(
            Path()
              ..moveTo(40, 30)
              ..quadraticBezierTo(38, 17, 26, 14),
            ink,
            6,
          );
          oval(25, 14, 14, 14, gold, shade: 0xffff8d54, line: 2.5);
        });
        oval(50, 55, 86, 74, 0xffd6f7ff, shade: 0xff7295fa, line: 3);
        pair(() => box(4, 45, 15, 23, 7, 0xffff79ac, shade: 0xffac3682));
      case Crew.boba:
        pair(() {
          oval(22, 43, 29, 52, 0xffc17553, shade: 0xff783c49, line: 3);
        });
      case Crew.kiko:
        draw(
          Path()
            ..moveTo(35, 30)
            ..quadraticBezierTo(27, 3, 45, 20)
            ..quadraticBezierTo(55, -3, 56, 19)
            ..quadraticBezierTo(74, 8, 61, 30)
            ..close(),
          gold,
        );
      case Crew.lumi:
        pair(() => oval(18, 70, 22, 19, white, line: 3));
      case Crew.piko:
        stroke(
          Path()
            ..moveTo(50, 29)
            ..lineTo(50, 12),
          ink,
          5,
        );
        oval(50, 13, 16, 16, 0xffffb965, shade: pink, line: 3);
        pair(() => box(4, 41, 16, 26, 7, gold, shade: 0xffff7695));
        box(11, 23, 78, 58, 21, top, shade: base, line: 3.4);
        box(17, 32, 66, 41, 16, 0xff372f73, shade: 0xff121335);
        pair(() {
          box(28, 43, 10, 17, 5, teal, line: 0);
          oval(25, 61, 10, 4, pink);
        });
        stroke(
          Path()
            ..moveTo(44, 57)
            ..quadraticBezierTo(50, 64, 56, 57),
          teal,
          3,
        );
        star(70, 34, 6, white);
        canvas.restore();
        return;
    }

    final face = Path()
      ..moveTo(50, 20)
      ..cubicTo(73, 20, 84, 33, 86, 52)
      ..cubicTo(94, 73, 72, 83, 50, 83)
      ..cubicTo(28, 83, 6, 73, 14, 52)
      ..cubicTo(16, 33, 27, 20, 50, 20)
      ..close();
    draw(face, top, shade: base, line: 3.1);
    canvas.save();
    canvas.clipPath(face);
    if (crew == Crew.mochi || crew == Crew.mika || crew == Crew.boba) {
      oval(50, 78, 78, 37, milk);
    }
    if (crew == Crew.boba) {
      oval(70, 42, 37, 44, 0xffc07950);
      oval(32, 41, 12, 5, 0xffc07950);
      oval(68, 41, 12, 5, milk);
    }
    if (crew == Crew.raka) {
      pair(() {
        oval(16, 45, 11, 8, 0xff00a394);
        oval(23, 39, 6, 5, 0xff00a394);
      });
    }
    if (crew == Crew.mika) {
      oval(50, 34, 16, 16, gold);
      oval(54, 31, 13, 14, 0xffa58aef);
      pair(() => star(34, 35, 4, milk));
    }
    if (crew == Crew.zumi) {
      oval(50, 36, 11, 10, 0xff3bb273);
      pair(() => oval(38, 37, 6, 5, 0xff3bb273));
    }
    canvas.restore();
    if (crew == Crew.mochi) {
      draw(
        Path()
          ..moveTo(37, 20)
          ..cubicTo(34, 5, 66, 5, 63, 20)
          ..quadraticBezierTo(50, 45, 37, 20),
        0xffff8494,
        shade: 0xffff335d,
      );
      draw(
        Path()
          ..moveTo(39, 13)
          ..lineTo(45, 7)
          ..lineTo(50, 10)
          ..lineTo(56, 6)
          ..lineTo(62, 13)
          ..close(),
        0xff70ee88,
        line: 2,
      );
      pair(() => oval(45, 19, 3, 4, milk));
      oval(50, 24, 3, 4, milk);
    }
    if (crew == Crew.kiko) {
      box(12, 29, 76, 12, 6, 0xff643f69);
      pair(() {
        oval(33, 32, 30, 25, 0xffe78742, line: 3);
        oval(33, 32, 22, 17, 0xff2565bf, shade: teal, line: 2);
        stroke(
          Path()
            ..moveTo(28, 33)
            ..lineTo(34, 28),
          white,
          3,
        );
      });
    }
    if (crew == Crew.lumi) {
      draw(
        Path()
          ..moveTo(24, 34)
          ..quadraticBezierTo(47, -3, 77, 14)
          ..lineTo(62, 20)
          ..lineTo(77, 34)
          ..close(),
        0xffa78bff,
        shade: 0xff4837bf,
      );
      box(14, 29, 72, 12, 6, 0xff704bf0, shade: 0xff4830b6);
      star(64, 31, 10, gold);
    }
    pair(() {
      oval(24, 64, 12, 6, 0xdfff7594);
      if (crew == Crew.zumi) {
        oval(32, 53, 19, 21, ink);
        star(32, 53, 7, teal);
      } else {
        oval(33, 54, 12, 16, ink);
        oval(31, 51, 4.8, 5, white);
        oval(35, 58, 4, 3.5, 0xff9770ef);
      }
    });
    if (crew == Crew.kiko) {
      oval(50, 63, 18, 12, 0xffff8054, line: 2.5);
      stroke(
        Path()
          ..moveTo(44, 62)
          ..lineTo(56, 62),
        ink,
        1.7,
      );
    } else if (crew == Crew.lumi || crew == Crew.zumi) {
      draw(
        Path()
          ..moveTo(43, 61)
          ..lineTo(57, 61)
          ..quadraticBezierTo(50, 78, 43, 61),
        pink,
        line: 2.6,
      );
    } else {
      oval(50, 60, 8, 5, ink);
      pair(
        () => stroke(
          Path()
            ..moveTo(50, 61)
            ..quadraticBezierTo(46, 69, 41, 64),
          ink,
          2.7,
        ),
      );
      if (crew == Crew.raka) {
        pair(
          () => draw(
            Path()
              ..moveTo(42, 65)
              ..lineTo(46, 71)
              ..lineTo(48, 65)
              ..close(),
            white,
            line: 1.4,
          ),
        );
      }
    }
    canvas.restore();
  }
}
