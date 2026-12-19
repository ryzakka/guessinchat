import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/arcade_motion.dart';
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

enum CrewMood {
  idle('Santai'),
  typing('Mengetik'),
  sent('Terkirim'),
  laugh('Tertawa'),
  loved('Dapat reaksi'),
  focus('Fokus'),
  hurry('Waktu menipis'),
  correct('Benar'),
  wrong('Belum tepat'),
  timeout('Waktu habis'),
  streak('Beruntun'),
  winner('Juara'),
  finish('Selesai');

  const CrewMood(this.label);
  final String label;

  static CrewMood round({
    required int seconds,
    required bool answered,
    required bool closed,
    required String? choice,
    required String correctKey,
    int streak = 0,
  }) {
    if (answered && choice != null && correctKey.isNotEmpty) {
      if (choice != correctKey) return wrong;
      return streak >= 3 ? CrewMood.streak : correct;
    }
    if (answered) return focus;
    if (seconds <= 0) return timeout;
    if (closed) return finish;
    return seconds <= 5 ? hurry : focus;
  }

  static CrewMood podium(int rank) => switch (rank) {
    1 => winner,
    2 || 3 => correct,
    _ => finish,
  };
}

class PlayerPortrait extends StatelessWidget {
  const PlayerPortrait(this.id, {super.key, required this.size, this.mood});

  /// Leave null for static thumbnails, particularly in long lists of messages.
  final CrewMood? mood;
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
    final reduced = MediaQuery.disableAnimationsOf(context);
    final animated = mood != null && !reduced;
    final phase = animated ? ArcadeMotion.clock(context) : null;
    Widget paint(double t) => CustomPaint(
      size: Size.square(size),
      painter: _Portrait(crew, mood ?? CrewMood.idle, phase, t),
    );
    return Semantics(
      label: mood == null ? crew.name : '${crew.name}, ${mood!.label}',
      image: true,
      child: RepaintBoundary(
        child: !animated
            ? paint(1)
            : TweenAnimationBuilder<double>(
                key: ValueKey((crew, mood)),
                duration: const Duration(milliseconds: 1050),
                tween: Tween(begin: 0, end: 1),
                builder: (_, t, _) => paint(t),
              ),
      ),
    );
  }
}

/// Artwork in a 100×100 view box, drawn at the target resolution even for
/// the small player stacks. No external fonts or network images required.
class _Portrait extends CustomPainter {
  _Portrait(this.crew, this.mood, this.clock, this.t) : super(repaint: clock);
  final CrewMood mood;
  final Animation<double>? clock;
  final double t;
  final Crew crew;
  static const ink = 0xff221641,
      milk = 0xfffff8e5,
      white = 0xffffffff,
      pink = 0xffff7796,
      gold = 0xffffd856,
      teal = 0xff56ffe3;
  @override
  bool shouldRepaint(_Portrait oldDelegate) =>
      oldDelegate.crew != crew ||
      oldDelegate.mood != mood ||
      oldDelegate.clock != clock ||
      oldDelegate.t != t;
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
    // A one-shot reaction and the shared idle clock are independent. Timer
    // rebuilds therefore never restart a jump or interrupt a blink.
    final phase = ((clock?.value ?? 0) * 3 + crew.index * .13) % 1;
    final breath = clock == null ? 0.0 : math.sin(phase * 4 * math.pi);
    final blink = clock != null && phase > .92 && phase < .96;
    final wave = math.sin(math.pi * t);
    final jump = math.sin(math.pi * t * 2).abs() * (1 - t);
    final robot = crew == Crew.piko;
    final happy = mood == CrewMood.correct || mood == CrewMood.finish;
    final brilliant = mood == CrewMood.winner || mood == CrewMood.streak;
    final hurried = mood == CrewMood.hurry;
    final typing = mood == CrewMood.typing;
    final sent = mood == CrewMood.sent;
    final laughing = mood == CrewMood.laugh;
    final loved = mood == CrewMood.loved;
    final tap = clock == null ? 0.0 : math.sin(phase * math.pi * 32);
    final chuckle = math.sin(t * math.pi * 4).abs() * wave;
    final sad = mood == CrewMood.wrong || mood == CrewMood.timeout;
    final accent = robot ? teal : ink;
    final faceY = robot ? 51.0 : 54.0;
    final mouthY = robot ? 59.0 : 63.0;
    final sway = sad ? math.sin(math.pi * 8 * t) * wave : 0.0;
    final lift = laughing
        ? 10 * chuckle
        : sent || loved
        ? 12 * jump
        : brilliant
        ? jump * 14
        : happy
        ? jump * 10
        : 0.0;
    final tilt = typing
        ? tap * .025
        : sent
        ? .12 * wave
        : loved || laughing
        ? -.09 * math.sin(t * math.pi * 6) * wave
        : brilliant
        ? wave * math.sin(math.pi * 4 * t) * .16
        : sad
        ? sway * .1
        : 0.0;
    // Keep the crown and ear tips inside the portrait during the jump.
    final space = mood == CrewMood.winner ? 5.0 : 0.0;
    final zoom = 1 - (space + lift * .86) / 100;
    canvas.translate(50 + sway * 3, 87 - lift);
    canvas.scale(zoom);
    canvas.rotate(tilt);
    canvas.scale(
      1 + wave * .025,
      1 + breath * .018 - (sad ? .075 * wave : 0.0),
    );
    canvas.translate(-50, -87);

    void heart(double x, double y, double radius) {
      canvas.save();
      canvas.translate(x, y);
      canvas.scale(radius / 10);
      draw(
        Path()
          ..moveTo(0, 9)
          ..cubicTo(-20, -4, -6, -15, 0, -6)
          ..cubicTo(6, -15, 20, -4, 0, 9)
          ..close(),
        0xffff81a9,
        shade: 0xffff2469,
        line: robot ? 0 : 2,
      );
      oval(-4, -4, 3, 3, white);
      canvas.restore();
    }

    void keyboard() {
      box(20, 78, 60, 17, 5, 0xff5440bc, shade: ink, line: 2);
      for (var i = 0; i < 7; i++) {
        box(24 + i * 7.6, 82, 6, 4, 1, i == 3 ? gold : teal, line: 0);
      }
      box(39, 89, 22, 3, 1, milk, line: 0);
      for (final side in [-1, 1]) {
        oval(
          50 + side * 21.0,
          80 + side * tap * 4,
          17,
          12,
          top,
          shade: base,
          line: 2.4,
        );
      }
    }

    // Facial features are redrawn for each pose, including Piko's LED visor.
    void expression() {
      pair(() {
        final y = faceY;
        oval(robot ? 25 : 23, y + 10, robot ? 9 : 12, 5, 0xdfff7594);
        if (mood == CrewMood.focus) {
          stroke(
            Path()
              ..moveTo(26, y - 14)
              ..lineTo(39, y - 10),
            accent,
            2.8,
          );
        }
        if (loved) {
          heart(33, y, 10 + breath + wave);
        } else if (laughing) {
          stroke(
            Path()
              ..moveTo(26, y - 6)
              ..lineTo(39, y)
              ..lineTo(26, y + 5),
            accent,
            4,
          );
          oval(23, y + 6 + chuckle * 4, 7, 10, 0xff78edff, line: 1.5);
        } else if (sent) {
          // Squint with delight as the paper plane takes off.
          stroke(
            Path()
              ..moveTo(26, y + 1)
              ..quadraticBezierTo(33, y - 8, 40, y + 1),
            accent,
            4,
          );
        } else if (typing && !blink) {
          oval(34, y + 2, 12, 14, accent);
          oval(33, y + 1, 5, 5, white);
        } else if (brilliant) {
          if (!robot) oval(33, y, 18, 19, ink);
          star(33, y, 7.2 + breath * .8, robot ? teal : gold);
        } else if (happy) {
          stroke(
            Path()
              ..moveTo(26, y + 2)
              ..quadraticBezierTo(33, y - 10, 40, y + 2),
            accent,
            4,
          );
        } else if (sad) {
          if (mood == CrewMood.timeout) {
            stroke(
              Path()
                ..moveTo(28, y - 5)
                ..lineTo(38, y + 5)
                ..moveTo(38, y - 5)
                ..lineTo(28, y + 5),
              accent,
              3.8,
            );
          } else {
            stroke(
              Path()
                ..moveTo(26, y - 4)
                ..lineTo(38, y)
                ..lineTo(26, y + 4),
              accent,
              3.6,
            );
          }
        } else if (blink) {
          stroke(
            Path()
              ..moveTo(27, y)
              ..quadraticBezierTo(33, y + 3, 39, y),
            accent,
            3.6,
          );
        } else if (hurried) {
          oval(33, y, 16, 17, white, line: robot ? 0 : 2.4);
          oval(33, y, 7, 10, ink);
          oval(32, y - 2, 3, 3, white);
        } else if (robot) {
          box(28, 43, 10, 16, 5, teal, line: 0);
        } else if (crew == Crew.zumi) {
          oval(32, 53, 19, 21, ink);
          star(32, 53, 7, teal);
        } else {
          final look = mood == CrewMood.focus ? 1.0 : 0.0;
          oval(33 + look, 54, 12, 16, ink);
          oval(31 + look, 51, 4.8, 5, white);
          oval(35 + look, 58, 4, 3.5, 0xff9770ef);
        }
      });
      final y = mouthY;
      if (typing) {
        oval(50, y + 3, 8, 7, robot ? teal : pink, line: 2.2);
        keyboard();
      } else if (laughing) {
        draw(
          Path()
            ..moveTo(38, y - 2)
            ..lineTo(62, y - 2)
            ..cubicTo(
              60,
              y + 15 + chuckle * 5,
              40,
              y + 15 + chuckle * 5,
              38,
              y - 2,
            )
            ..close(),
          robot ? teal : pink,
        );
        stroke(
          Path()
            ..moveTo(43, y)
            ..lineTo(57, y),
          white,
          2.5,
        );
      } else if (loved || sent) {
        stroke(
          Path()
            ..moveTo(42, y)
            ..quadraticBezierTo(50, y + 10, 58, y),
          accent,
          3.5,
        );
        if (loved) {
          heart(85, 28 - wave * 9, 8 + wave * 2);
          heart(12, 42 - wave * 13, 6 + wave * 2);
        } else {
          canvas.save();
          canvas.translate(79 + 10 * t, 40 - 27 * t);
          draw(
            Path()
              ..moveTo(-15, 0)
              ..lineTo(8, -10)
              ..lineTo(2, 12)
              ..lineTo(-5, 5)
              ..lineTo(-9, 10)
              ..lineTo(-9, 4)
              ..close(),
            milk,
            shade: teal,
            line: 2,
          );
          stroke(
            Path()
              ..moveTo(-8, 4)
              ..lineTo(4, -6),
            ink,
            1.6,
          );
          canvas.restore();
        }
      } else if (happy || brilliant) {
        final depth = brilliant ? 18.0 : 14.0;
        draw(
          Path()
            ..moveTo(40, y - 2)
            ..lineTo(60, y - 2)
            ..quadraticBezierTo(50, y + depth, 40, y - 2),
          robot
              ? teal
              : crew == Crew.kiko
              ? 0xffff8239
              : pink,
          line: 2.6,
        );
        if (!robot) {
          stroke(
            Path()
              ..moveTo(45, y)
              ..lineTo(55, y),
            white,
            2,
          );
        }
        final scale = 4 + wave * 3 + breath;
        star(10, 36 - lift * .3, scale, gold);
        star(87, 19 + lift * .35, scale + 2, brilliant ? gold : white);
        if (brilliant) {
          if (mood == CrewMood.winner) {
            // A small raised crown leaves the ears and visor visible.
            canvas.save();
            canvas.translate(50, 14 - 3 * wave);
            canvas.rotate(-.14 + breath * .06);
            draw(
              Path()
                ..moveTo(-13, 5)
                ..lineTo(-17, -8)
                ..lineTo(-6, -3)
                ..lineTo(0, -13)
                ..lineTo(7, -3)
                ..lineTo(17, -8)
                ..lineTo(13, 5)
                ..close(),
              milk,
              shade: gold,
              line: 2.3,
            );
            box(-14, 4, 28, 5, 2, gold, line: 2);
            oval(0, 1, 6, 6, pink, line: 1);
            canvas.restore();
          }
          star(89, 72, scale, teal);
          star(20, 82, scale, white);
        }
      } else if (sad) {
        stroke(
          Path()
            ..moveTo(43, y + 4)
            ..quadraticBezierTo(50, y - 5, 57, y + 4),
          accent,
          3.5,
        );
        final drop = wave * 6;
        draw(
          Path()
            ..moveTo(74, y - 4 + drop)
            ..quadraticBezierTo(62, y + 10 + drop, 74, y + 11 + drop)
            ..quadraticBezierTo(84, y + 11 + drop, 74, y - 4 + drop),
          0xff6adfff,
          line: 1.6,
        );
      } else if (hurried) {
        oval(50, y + 2, 9, 9 + breath * 2, robot ? teal : pink, line: 2.8);
        stroke(
          Path()
            ..moveTo(86, 13 + breath * 2)
            ..lineTo(83, 23 + breath * 2),
          gold,
          5,
        );
        oval(82, 30 + breath * 2, 5, 5, gold);
      } else if (robot) {
        stroke(
          Path()
            ..moveTo(44, 58)
            ..quadraticBezierTo(50, 65, 56, 58),
          teal,
          3,
        );
      } else if (crew == Crew.kiko) {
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
    }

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
        expression();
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
    expression();
    canvas.restore();
  }
}
