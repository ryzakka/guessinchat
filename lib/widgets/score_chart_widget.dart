// lib/widgets/score_chart_widget.dart
//
// Widget grafik perkembangan skor pemain.
// Menampilkan skor per-room dari tabel `scores` (ordered by updated_at).
// Desain: card putih bertema warna avatar, sparkline animasi,
// stat mini (best session, rata-rata, trend).

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:guessinchat/app_theme.dart';

// ─────────────────────────────────────────────────────────────
// PUBLIC WIDGET
// ─────────────────────────────────────────────────────────────

class ScoreChartWidget extends StatefulWidget {
  final String userId;
  final Color accentColor;

  const ScoreChartWidget({
    super.key,
    required this.userId,
    required this.accentColor,
  });

  @override
  State<ScoreChartWidget> createState() => _ScoreChartWidgetState();
}

class _ScoreChartWidgetState extends State<ScoreChartWidget>
    with SingleTickerProviderStateMixin {
  final _sb = Supabase.instance.client;

  List<_ScorePoint> _points = [];
  bool _isLoading = true;
  int _selectedIdx = -1;

  late final AnimationController _drawAnim;
  late final Animation<double> _draw;

  @override
  void initState() {
    super.initState();
    _drawAnim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400));
    _draw = CurvedAnimation(parent: _drawAnim, curve: Curves.easeOutCubic);
    _load();
  }

  @override
  void dispose() {
    _drawAnim.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      List<dynamic> raw;

      try {
        raw = await _sb
            .from('scores')
            .select('score, updated_at, room_code, rooms!inner(name)')
            .eq('user_id', widget.userId)
            .order('updated_at', ascending: true)
            .limit(20);
      } catch (e, st) {
        // Beberapa proyek Supabase tidak mengekspos relasi PostgREST
        // scores.room_code -> rooms.code sebagai `rooms!inner(...)`.
        // Jangan biarkan grafik kosong diam-diam; fallback ke data scores saja.
        debugPrint('[ScoreChartWidget] relational query failed: $e');
        debugPrint('$st');
        raw = await _sb
            .from('scores')
            .select('score, updated_at, room_code')
            .eq('user_id', widget.userId)
            .order('updated_at', ascending: true)
            .limit(20);
      }

      final pts = raw.map((r) {
        final row = Map<String, dynamic>.from(r as Map);
        final joinedRoom = row['rooms'];
        final roomName = joinedRoom is Map<String, dynamic>
            ? joinedRoom['name']?.toString() ?? row['room_code']?.toString() ?? '?'
            : row['room_code']?.toString() ?? '?';

        final rawScore = row['score'];
        final score = rawScore is int
            ? rawScore
            : int.tryParse(rawScore?.toString() ?? '') ?? 0;

        return _ScorePoint(
          score: score,
          date: DateTime.tryParse(row['updated_at']?.toString() ?? '') ??
              DateTime.now(),
          roomName: roomName,
        );
      }).toList();

      if (!mounted) return;
      setState(() {
        _points = pts;
        _isLoading = false;
        _selectedIdx = pts.isNotEmpty ? pts.length - 1 : -1;
      });
      _drawAnim.forward();
    } catch (e, st) {
      debugPrint('[ScoreChartWidget] load error: $e');
      debugPrint('$st');
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.accentColor;
    final dark = _darken(color, 0.18);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.18)),
        boxShadow: [
          BoxShadow(
              color: dark.withValues(alpha: 0.30),
              blurRadius: 0,
              offset: const Offset(0, 5)),
          BoxShadow(
              color: color.withValues(alpha: 0.10),
              blurRadius: 18,
              offset: const Offset(0, 8)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(children: [
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'GRAFIK SKOR',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    color: color,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '📈 ${_points.length} sesi',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textHint,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ]),

            const SizedBox(height: 14),

            if (_isLoading)
              _buildSkeleton(color)
            else if (_points.isEmpty)
              _buildEmpty(color)
            else ...[
                // Selected point info
                _buildSelectedInfo(color),
                const SizedBox(height: 16),
                // Chart
                _buildChart(color),
                const SizedBox(height: 14),
                // Mini stats row
                _buildMiniStats(color),
              ],
          ],
        ),
      ),
    );
  }

  // ── Selected point tooltip ──────────────────────────────────
  Widget _buildSelectedInfo(Color color) {
    if (_selectedIdx < 0 || _selectedIdx >= _points.length) {
      return const SizedBox(height: 40);
    }
    final pt = _points[_selectedIdx];
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    final dateStr =
        '${pt.date.day} ${months[pt.date.month - 1]} ${pt.date.year}';

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: Container(
        key: ValueKey(_selectedIdx),
        padding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.15)),
        ),
        child: Row(children: [
          Text(
            '${pt.score}',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: color,
              letterSpacing: -1.0,
              height: 1,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            'poin',
            style: TextStyle(
              fontSize: 12,
              color: color.withValues(alpha: 0.7),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pt.roomName,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    dateStr,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppTheme.textHint,
                    ),
                  ),
                ]),
          ),
          // Trend arrow vs previous
          if (_selectedIdx > 0)
            _TrendChip(
              current: _points[_selectedIdx].score,
              previous: _points[_selectedIdx - 1].score,
              color: color,
            ),
        ]),
      ),
    );
  }

  // ── Sparkline chart ─────────────────────────────────────────
  Widget _buildChart(Color color) {
    return SizedBox(
      height: 110,
      child: AnimatedBuilder(
        animation: _draw,
        builder: (_, __) => GestureDetector(
          onTapDown: (d) => _handleTap(d.localPosition),
          child: CustomPaint(
            size: const Size(double.infinity, 110),
            painter: _SparklinePainter(
              points: _points,
              progress: _draw.value,
              color: color,
              selectedIdx: _selectedIdx,
            ),
          ),
        ),
      ),
    );
  }

  void _handleTap(Offset pos) {
    if (_points.isEmpty) return;
    // Find nearest point
    final w = context.size?.width ?? 300;
    final chartW = w - 40; // padding
    final step = chartW / (_points.length - 1).toDouble().clamp(1, 999);
    int nearest = 0;
    double minDist = double.infinity;
    for (int i = 0; i < _points.length; i++) {
      final x = i * step;
      final dist = (pos.dx - x).abs();
      if (dist < minDist) {
        minDist = dist;
        nearest = i;
      }
    }
    setState(() => _selectedIdx = nearest);
  }

  // ── Mini stats ──────────────────────────────────────────────
  Widget _buildMiniStats(Color color) {
    if (_points.isEmpty) return const SizedBox.shrink();
    final scores = _points.map((p) => p.score).toList();
    final best = scores.reduce(math.max);
    final avg = scores.reduce((a, b) => a + b) / scores.length;
    final isImproving = scores.length >= 2 &&
        scores.last > scores.first;

    return Row(children: [
      _MiniStat(label: 'Terbaik', value: '$best', emoji: '🏆', color: color),
      const SizedBox(width: 8),
      _MiniStat(
          label: 'Rata-rata',
          value: avg.toStringAsFixed(0),
          emoji: '📊',
          color: AppTheme.sky),
      const SizedBox(width: 8),
      _MiniStat(
          label: 'Tren',
          value: isImproving ? 'Naik' : 'Pantau',
          emoji: isImproving ? '📈' : '➡️',
          color: isImproving ? AppTheme.success : AppTheme.warningAmber),
    ]);
  }

  // ── Skeleton & empty ────────────────────────────────────────
  Widget _buildSkeleton(Color color) {
    return Column(children: [
      Container(
        height: 40,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      const SizedBox(height: 12),
      Container(
        height: 110,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ]);
  }

  Widget _buildEmpty(Color color) {
    return Container(
      height: 120,
      alignment: Alignment.center,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('📊', style: const TextStyle(fontSize: 36)),
        const SizedBox(height: 8),
        const Text(
          'Belum ada data skor',
          style: TextStyle(
            color: AppTheme.textHint,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Mulai bermain untuk melihat grafik!',
          style: TextStyle(color: AppTheme.textHint, fontSize: 11),
        ),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// TREND CHIP
// ─────────────────────────────────────────────────────────────

class _TrendChip extends StatelessWidget {
  final int current, previous;
  final Color color;
  const _TrendChip(
      {required this.current, required this.previous, required this.color});

  @override
  Widget build(BuildContext context) {
    final diff = current - previous;
    final isUp = diff > 0;
    final c = isUp ? AppTheme.success : AppTheme.error;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(isUp ? '▲' : '▼',
            style: TextStyle(fontSize: 9, color: c, fontWeight: FontWeight.w900)),
        const SizedBox(width: 2),
        Text(
          '${diff.abs()}',
          style: TextStyle(
              fontSize: 11, color: c, fontWeight: FontWeight.w800),
        ),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// MINI STAT CHIP
// ─────────────────────────────────────────────────────────────

class _MiniStat extends StatelessWidget {
  final String label, value, emoji;
  final Color color;
  const _MiniStat(
      {required this.label,
        required this.value,
        required this.emoji,
        required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.15)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(emoji, style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: -0.3,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 9,
              color: AppTheme.textHint,
              fontWeight: FontWeight.w600,
            ),
          ),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// DATA MODEL
// ─────────────────────────────────────────────────────────────

class _ScorePoint {
  final int score;
  final DateTime date;
  final String roomName;
  const _ScorePoint(
      {required this.score, required this.date, required this.roomName});
}

// ─────────────────────────────────────────────────────────────
// SPARKLINE PAINTER
// ─────────────────────────────────────────────────────────────

class _SparklinePainter extends CustomPainter {
  final List<_ScorePoint> points;
  final double progress;
  final Color color;
  final int selectedIdx;

  const _SparklinePainter({
    required this.points,
    required this.progress,
    required this.color,
    required this.selectedIdx,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final maxScore = points.map((p) => p.score).reduce(math.max).toDouble();
    final minScore = points.map((p) => p.score).reduce(math.min).toDouble();
    final range = (maxScore - minScore).clamp(1.0, double.infinity);

    final w = size.width;
    final h = size.height;
    final step = points.length > 1 ? w / (points.length - 1) : w;

    Offset toOffset(int i) {
      final x = i * step;
      final normalized = (points[i].score - minScore) / range;
      final y = h - (normalized * (h - 20) + 10);
      return Offset(x, y);
    }

    // Build full path
    final path = Path();
    final fillPath = Path();

    for (int i = 0; i < points.length; i++) {
      final o = toOffset(i);
      if (i == 0) {
        path.moveTo(o.dx, o.dy);
        fillPath.moveTo(o.dx, h);
        fillPath.lineTo(o.dx, o.dy);
      } else {
        // Smooth bezier
        final prev = toOffset(i - 1);
        final cp1 = Offset((prev.dx + o.dx) / 2, prev.dy);
        final cp2 = Offset((prev.dx + o.dx) / 2, o.dy);
        path.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, o.dx, o.dy);
        fillPath.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, o.dx, o.dy);
      }
    }
    fillPath.lineTo(toOffset(points.length - 1).dx, h);
    fillPath.close();

    // Clip to progress
    final clipRect = Rect.fromLTRB(0, 0, w * progress, h + 10);
    canvas.save();
    canvas.clipRect(clipRect);

    // Draw fill gradient
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.25),
          color.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(fillPath, fillPaint);

    // Draw line
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);

    canvas.restore();

    // Draw dots
    for (int i = 0; i < points.length; i++) {
      if (i / (points.length - 1).clamp(1, 999) > progress) break;
      final o = toOffset(i);
      final isSelected = i == selectedIdx;

      if (isSelected) {
        // Outer ring
        canvas.drawCircle(
          o,
          9,
          Paint()..color = color.withValues(alpha: 0.2),
        );
      }

      canvas.drawCircle(
        o,
        isSelected ? 5.5 : 3.5,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        o,
        isSelected ? 4.0 : 2.5,
        Paint()..color = color,
      );
    }

    // Baseline grid
    final gridPaint = Paint()
      ..color = color.withValues(alpha: 0.08)
      ..strokeWidth = 1;
    for (int row = 0; row <= 3; row++) {
      final y = h / 3 * row;
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.progress != progress || old.selectedIdx != selectedIdx;
}

// ─────────────────────────────────────────────────────────────
// HELPERS
// ─────────────────────────────────────────────────────────────

Color _darken(Color c, [double amt = 0.18]) =>
    HSLColor.fromColor(c)
        .withLightness(
        (HSLColor.fromColor(c).lightness - amt).clamp(0.0, 1.0))
        .toColor();