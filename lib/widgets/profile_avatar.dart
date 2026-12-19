import 'package:flutter/material.dart';
import '../app_theme.dart';
import 'galaxy_crew.dart';

class ProfileFrameStyle {
  final String id, label, icon;
  final List<Color> colors;
  final bool gradient;
  final double w;
  final bool dashed;
  const ProfileFrameStyle(
    this.id,
    this.label,
    this.icon,
    this.colors, {
    this.gradient = false,
    this.w = 3,
    this.dashed = false,
  });
}

const kFrames = [
  ProfileFrameStyle('none', 'Polos', '⬜', [AppTheme.border], w: 2),
  ProfileFrameStyle('classic', 'Klasik', '🔵', [AppTheme.primary]),
  ProfileFrameStyle('bold', 'Tebal', '⚫', [AppTheme.textDark], w: 5),
  ProfileFrameStyle(
    'fire',
    'Api',
    '🔥',
    [AppTheme.error, AppTheme.orangeLight],
    gradient: true,
    w: 4,
  ),
  ProfileFrameStyle(
    'ocean',
    'Laut',
    '🌊',
    [AppTheme.sky, AppTheme.cyan],
    gradient: true,
    w: 4,
  ),
  ProfileFrameStyle(
    'forest',
    'Hutan',
    '🌿',
    [AppTheme.emerald, AppTheme.success],
    gradient: true,
    w: 4,
  ),
  ProfileFrameStyle(
    'galaxy',
    'Galaksi',
    '🌌',
    [AppTheme.primaryDark, AppTheme.primaryLight, AppTheme.cyan],
    gradient: true,
    w: 4,
  ),
  ProfileFrameStyle(
    'gold',
    'Emas',
    '🏆',
    [AppTheme.warningAmber, AppTheme.warning],
    gradient: true,
    w: 4,
  ),
  ProfileFrameStyle(
    'neon',
    'Neon',
    '⚡',
    [AppTheme.error, AppTheme.primaryDark],
    gradient: true,
    w: 5,
  ),
  ProfileFrameStyle(
    'rainbow',
    'Pelangi',
    '🌈',
    [
      AppTheme.error,
      AppTheme.warningAmber,
      AppTheme.emerald,
      AppTheme.sky,
      AppTheme.primaryDark,
    ],
    gradient: true,
    w: 5,
  ),
  ProfileFrameStyle(
    'pink',
    'Sakura',
    '🌸',
    [AppTheme.pink, AppTheme.orangeLight],
    gradient: true,
    w: 4,
  ),
  ProfileFrameStyle(
    'aurora',
    'Aurora',
    '🌌',
    [AppTheme.purple, AppTheme.sky, AppTheme.emerald],
    gradient: true,
    w: 5,
  ),
  ProfileFrameStyle(
    'sunset',
    'Senja',
    '🌅',
    [AppTheme.error, AppTheme.warningAmber, AppTheme.orange],
    gradient: true,
    w: 4,
  ),
  ProfileFrameStyle(
    'ice',
    'Es',
    '❄️',
    [AppTheme.cyan, Colors.white, AppTheme.sky],
    gradient: true,
    w: 4,
  ),
  ProfileFrameStyle(
    'rose',
    'Mawar',
    '🌹',
    [AppTheme.error, AppTheme.pink],
    gradient: true,
    w: 4,
  ),
  ProfileFrameStyle(
    'earth',
    'Bumi',
    '🌍',
    [AppTheme.success, AppTheme.emerald, AppTheme.sky],
    gradient: true,
    w: 4,
  ),
  ProfileFrameStyle('dark', 'Gelap', '🌑', [AppTheme.textDark], w: 4),
  ProfileFrameStyle('double', 'Ganda', '⭕', [AppTheme.primary], w: 2),
  ProfileFrameStyle(
    'dashed',
    'Putus',
    '〰️',
    [AppTheme.primary],
    dashed: true,
    w: 3,
  ),
];

ProfileFrameStyle profileFrame(String id) =>
    kFrames.firstWhere((f) => f.id == id, orElse: () => kFrames.first);
Color profileColor(String value) {
  final hex = value.replaceFirst('#', '');
  final rgb = int.tryParse(hex, radix: 16);
  return rgb != null && hex.length == 6
      ? Color(0xff000000 | rgb)
      : AppTheme.primary;
}

class ProfileFramedAvatar extends StatelessWidget {
  final String emoji;
  final Color color;
  final ProfileFrameStyle frame;
  final double size;
  final CrewMood? mood;
  const ProfileFramedAvatar({
    this.mood,
    super.key,
    required this.emoji,
    required this.color,
    required this.frame,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final w = frame.w.clamp(0.0, size * .055).toDouble();
    final framed = frame.id != 'none';
    final child = Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(framed ? w + 1 : 0),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-.3, -.5),
          radius: .85,
          colors: [
            Color.lerp(color, Colors.white, .38)!,
            color,
            Color.lerp(color, Colors.black, .36)!,
          ],
        ),
        border: framed && !frame.dashed && !frame.gradient
            ? Border.all(color: frame.colors.first, width: w)
            : null,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: frame.id == 'double'
              ? Border.all(color: Colors.white70, width: w * .65)
              : null,
        ),
        child: Center(
          child: PlayerPortrait(emoji, size: size, mood: mood),
        ),
      ),
    );
    if (frame.dashed) {
      return CustomPaint(
        foregroundPainter: _DashedPainter(frame.colors.first, w),
        child: child,
      );
    }
    if (frame.gradient) {
      return CustomPaint(
        foregroundPainter: _GradPainter(frame.colors, w),
        child: child,
      );
    }
    return child;
  }
}

class _GradPainter extends CustomPainter {
  final List<Color> colors;
  final double w;
  const _GradPainter(this.colors, this.w);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final paint = Paint()
      ..shader = SweepGradient(
        colors: [...colors, colors.first],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.width / 2 - w / 2,
      paint,
    );
  }

  @override
  bool shouldRepaint(_GradPainter o) => o.colors != colors || o.w != w;
}

class _DashedPainter extends CustomPainter {
  final Color color;
  final double w;
  const _DashedPainter(this.color, this.w);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radius = size.width / 2 - w / 2;
    const dashCount = 20;
    const gapFraction = 0.4;
    const dashAngle = (2 * 3.14159265) / dashCount;
    for (int i = 0; i < dashCount; i++) {
      final startAngle = i * dashAngle;
      final endAngle = startAngle + dashAngle * (1 - gapFraction);
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: radius),
        startAngle,
        endAngle - startAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedPainter o) => o.color != color || o.w != w;
}
