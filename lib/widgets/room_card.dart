// lib/widgets/room_card.dart
// RoomCard v13 — Quiz Arena Card Polish
//
// Filosofi:
//   • Satu kartu = tiket arena kuis yang ringkas — bisa lihat banyak ruang sekaligus
//   • Ruang biasa  : putih bersih, strip warna kiri, info padat
//   • Ruang turnamen: gelap bergradien emas, badge 🏆 mencolok, progress bar tipis
//   • Animasi entry stagger + press spring
//   • Presence badge live (StreamBuilder)

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/room.dart';
import '../app_theme.dart';
import 'package:guessinchat/widgets/game_art.dart';

// RoomCardMode dipertahankan untuk kompatibilitas
enum RoomCardMode { grid, full }

// ── Colour helpers ──────────────────────────────────────────────
Color _hexColor(String h) {
  try {
    return Color(int.parse(h.replaceFirst('#', '0xFF')));
  } catch (_) {
    return AppTheme.primary;
  }
}

Color _darken(Color c, [double f = 0.16]) {
  final h = HSLColor.fromColor(c);
  return h.withLightness((h.lightness - f).clamp(0.0, 1.0)).toColor();
}

Color _lighten(Color c, [double f = 0.28]) {
  final h = HSLColor.fromColor(c);
  return h
      .withLightness((h.lightness + f).clamp(0.0, 1.0))
      .withSaturation((h.saturation - 0.06).clamp(0.0, 1.0))
      .toColor();
}

// ════════════════════════════════════════════════════════════════
// PUBLIC WRAPPER — entry animation + press spring
// ════════════════════════════════════════════════════════════════
class RoomCard extends StatefulWidget {
  final Room room;
  final int index;
  final VoidCallback onJoin;
  final bool isOwned;
  final RoomCardMode mode;

  const RoomCard({
    super.key,
    required this.room,
    required this.index,
    required this.onJoin,
    this.isOwned = false,
    this.mode = RoomCardMode.full,
  });

  @override
  State<RoomCard> createState() => _RoomCardState();
}

class _RoomCardState extends State<RoomCard> with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final AnimationController _pressCtrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _fade = CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutCubic));
    Future.delayed(Duration(milliseconds: 30 + widget.index * 45), () {
      if (mounted) _entryCtrl.forward();
    });

    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
      lowerBound: 0.0,
      upperBound: 1.0,
    );
    _scale = Tween<double>(
      begin: 1.0,
      end: 0.972,
    ).animate(CurvedAnimation(parent: _pressCtrl, curve: Curves.easeIn));
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = _hexColor(widget.room.roomColor);
    final dark = _darken(accent);
    final light = _lighten(accent);

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: GestureDetector(
          onTapDown: (_) {
            HapticFeedback.lightImpact();
            _pressCtrl.forward();
          },
          onTapUp: (_) {
            _pressCtrl.reverse();
            widget.onJoin();
          },
          onTapCancel: () {
            _pressCtrl.reverse();
          },
          child: ScaleTransition(
            scale: _scale,
            child: widget.room.isTournamentRoom
                ? _TournamentCard(
              room: widget.room,
              accent: accent,
              dark: dark,
              light: light,
              isOwned: widget.isOwned,
            )
                : _RegularCard(
              room: widget.room,
              accent: accent,
              dark: dark,
              light: light,
              isOwned: widget.isOwned,
            ),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// REGULAR CARD — ruang biasa, terang bersih
// ════════════════════════════════════════════════════════════════
class _RegularCard extends StatelessWidget {
  final Room room;
  final Color accent, dark, light;
  final bool isOwned;
  const _RegularCard({
    required this.room,
    required this.accent,
    required this.dark,
    required this.light,
    required this.isOwned,
  });

  @override
  Widget build(BuildContext context) {
    final cat = room.preferredCategory ?? '';
    // Ambil kata pertama nama kategori saja (misal "🍔 Makanan" → "Makanan")
    final catShort = cat.isNotEmpty ? cat.split(' ').skip(1).join(' ') : '';

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.18), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: dark.withValues(alpha: 0.22),
            blurRadius: 0,
            offset: const Offset(0, 3),
          ),
          BoxShadow(
            color: accent.withValues(alpha: 0.07),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Strip warna kiri
            Container(
              width: 5,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [light, accent, dark],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),

            // Emoji icon
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.18),
                    width: 1,
                  ),
                ),
                child: Center(child: EmojiArt(room.roomIcon, size: 24)),
              ),
            ),

            // Info tengah
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Nama + badge
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            room.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A2332),
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                        if (isOwned) ...[
                          const SizedBox(width: 6),
                          _MicroBadge(
                            'HOST',
                            accent.withValues(alpha: 0.10),
                            accent,
                          ),
                        ],
                        if (room.hasPassword) ...[
                          const SizedBox(width: 4),
                          _MicroBadge(
                            'LOCK',
                            const Color(0xFFFEF3C7),
                            const Color(0xFFD97706),
                          ),
                        ],
                        const SizedBox(width: 12),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // Meta: host · kategori
                    Row(
                      children: [
                        if (room.hostName.isNotEmpty)
                          Flexible(
                            child: EmojiText(
                              '👑 ${room.hostName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.black.withValues(alpha: 0.35),
                              ),
                            ),
                          ),
                        if (room.hostName.isNotEmpty && catShort.isNotEmpty)
                          Text(
                            '  ·  ',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: Colors.black.withValues(alpha: 0.20),
                            ),
                          ),
                        if (catShort.isNotEmpty)
                          Flexible(
                            child: Text(
                              '📚 $catShort',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.black.withValues(alpha: 0.35),
                              ),
                            ),
                          ),
                      ],
                    ),

                    // Deskripsi ruang (jika ada)
                    if (room.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        room.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: accent.withValues(alpha: 0.70),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Presence kanan
            Padding(
              padding: const EdgeInsets.only(right: 13),
              child: Center(
                child: _LivePresence(roomCode: room.code, accent: accent),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// TOURNAMENT CARD — terang, corak berlian emas tipis
// ════════════════════════════════════════════════════════════════
const _kGold = Color(0xFFF59E0B);
const _kGoldDk = Color(0xFFB45309);
const _kGoldLt = Color(0xFFFEF3C7);

class _TournamentCard extends StatelessWidget {
  final Room room;
  final Color accent, dark, light;
  final bool isOwned;
  const _TournamentCard({
    required this.room,
    required this.accent,
    required this.dark,
    required this.light,
    required this.isOwned,
  });

  @override
  Widget build(BuildContext context) {
    final total = room.tournamentTotal.clamp(1, 9999);
    final current = room.tournamentCurrent.clamp(0, total);
    final frac = current / total;
    final isActive = room.tournamentMode;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        // Border: kombinasi accent ruang + sentuhan emas saat aktif
        border: Border.all(
          color: isActive
              ? accent.withValues(alpha: 0.55)
              : accent.withValues(alpha: 0.22),
          width: isActive ? 1.5 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: dark.withValues(alpha: isActive ? 0.28 : 0.18),
            blurRadius: 0,
            offset: const Offset(0, 3),
          ),
          BoxShadow(
            color: accent.withValues(alpha: 0.07),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: Stack(
        children: [
          // Corak berlian tipis berwarna accent ruang
          Positioned.fill(
            child: CustomPaint(painter: _DiamondPatternPainter(color: accent)),
          ),

          // Strip kiri: SELALU emas — penanda khas turnamen
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: Container(
              width: 5,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFFDE68A), _kGold, _kGoldDk],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),

          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(16, 10, 11, isActive ? 6 : 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Icon kustom dengan warna accent + lencana 🏆 emas
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.25),
                              width: 1,
                            ),
                          ),
                          child: Center(
                            child: EmojiArt(
                              room.roomIcon.isNotEmpty ? room.roomIcon : '🎮',
                              size: 24,
                            ),
                          ),
                        ),
                        // Lencana 🏆 emas — penanda turnamen tetap ada
                        Positioned(
                          right: -5,
                          bottom: -5,
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFDE68A), _kGold],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _kGold.withValues(alpha: 0.40),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                            child: const Center(
                              child: EmojiText(
                                '🏆',
                                style: TextStyle(fontSize: 8.5),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(width: 12),

                    // Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Nama + badge status + kunci
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  room.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF1A2332),
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              _TournamentStatusBadge(
                                isActive: isActive,
                                accent: accent,
                              ),
                              if (isOwned) ...[
                                const SizedBox(width: 4),
                                _MicroBadge(
                                  'HOST',
                                  accent.withValues(alpha: 0.10),
                                  accent,
                                ),
                              ],
                              if (room.hasPassword) ...[
                                const SizedBox(width: 4),
                                _MicroBadge(
                                  'LOCK',
                                  const Color(0xFFFEF3C7),
                                  const Color(0xFFD97706),
                                ),
                              ],
                              const SizedBox(width: 4),
                            ],
                          ),
                          const SizedBox(height: 4),

                          // Host · presence (presence pakai accent warna ruang)
                          Row(
                            children: [
                              if (room.hostName.isNotEmpty)
                                Flexible(
                                  child: EmojiText(
                                    '👑 ${room.hostName}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black.withValues(
                                        alpha: 0.35,
                                      ),
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 8),
                              _LivePresence(
                                roomCode: room.code,
                                accent: accent,
                              ),
                            ],
                          ),

                          // Kategori & kesulitan turnamen
                          if (room.nextTournamentCategory.isNotEmpty ||
                              room.nextTournamentDifficulty.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                if (room.nextTournamentCategory.isNotEmpty)
                                  _TournamentChip(
                                    label: room.nextTournamentCategory
                                        .split(' ')
                                        .take(2)
                                        .join(' '),
                                    accent: accent,
                                  ),
                                if (room.nextTournamentCategory.isNotEmpty &&
                                    room.nextTournamentDifficulty.isNotEmpty)
                                  const SizedBox(width: 4),
                                if (room.nextTournamentDifficulty.isNotEmpty)
                                  _TournamentChip(
                                    label: _diffLabel(
                                      room.nextTournamentDifficulty,
                                    ),
                                    accent: _kGold,
                                  ),
                              ],
                            ),
                          ],

                          // Deskripsi (jika ada) — pakai accent ruang
                          if (room.description.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              room.description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                fontStyle: FontStyle.italic,
                                color: accent.withValues(alpha: 0.70),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Progress bar — pakai accent ruang
              if (isActive || current > 0)
                _TournamentProgressBar(
                  frac: frac,
                  current: current,
                  total: total,
                  accent: accent,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// DIFFICULTY LABEL HELPER
// ════════════════════════════════════════════════════════════════
String _diffLabel(String key) {
  switch (key) {
    case 'mudah':
      return '😊 Mudah';
    case 'sedang':
      return '🤔 Sedang';
    case 'sulit':
      return '🔥 Sulit';
    default:
      return key;
  }
}

// ════════════════════════════════════════════════════════════════
// TOURNAMENT CHIP — tag kecil kategori / kesulitan
// ════════════════════════════════════════════════════════════════
class _TournamentChip extends StatelessWidget {
  final String label;
  final Color accent;
  const _TournamentChip({required this.label, required this.accent});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: accent.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: accent.withValues(alpha: 0.25), width: 0.8),
    ),
    child: EmojiText(
      label,
      style: TextStyle(
        fontSize: 9.5,
        fontWeight: FontWeight.w700,
        color: accent,
      ),
    ),
  );
}

// ════════════════════════════════════════════════════════════════
// TOURNAMENT STATUS BADGE
// ════════════════════════════════════════════════════════════════
class _TournamentStatusBadge extends StatelessWidget {
  final bool isActive;
  final Color accent;
  const _TournamentStatusBadge({required this.isActive, required this.accent});

  @override
  Widget build(BuildContext context) {
    if (isActive) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [accent, _darken(accent, 0.12)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(7),
          boxShadow: [
            BoxShadow(
              color: _darken(accent).withValues(alpha: 0.35),
              blurRadius: 0,
              offset: const Offset(0, 1.5),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.65),
                    blurRadius: 3,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            const Text(
              'LIVE',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      );
    }
    // Idle: badge emas sebagai penanda turnamen
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: _kGoldLt,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: _kGold.withValues(alpha: 0.40)),
      ),
      child: const Text(
        'TURNAMEN',
        style: TextStyle(
          fontSize: 8.5,
          fontWeight: FontWeight.w800,
          color: _kGoldDk,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// TOURNAMENT PROGRESS BAR
// ════════════════════════════════════════════════════════════════
class _TournamentProgressBar extends StatelessWidget {
  final double frac;
  final int current, total;
  final Color accent;
  const _TournamentProgressBar({
    required this.frac,
    required this.current,
    required this.total,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: _kGold.withValues(alpha: 0.20))),
        color: _kGoldLt.withValues(alpha: 0.50),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Track
          Container(height: 5, color: _kGold.withValues(alpha: 0.08)),
          // Fill
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: frac.clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => FractionallySizedBox(
              widthFactor: v,
              child: Container(
                height: 5,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFDE68A), _kGold, Color(0xFFD97706)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _kGold.withValues(alpha: 0.40),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Label soal
          Positioned(
            right: 8,
            bottom: 5,
            child: Text(
              '$current/$total soal',
              style: TextStyle(
                fontSize: 8.5,
                fontWeight: FontWeight.w800,
                color: _kGoldDk.withValues(alpha: 0.65),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════
// LIVE PRESENCE
// ════════════════════════════════════════════════════════════════
class _LivePresence extends StatelessWidget {
  final String roomCode;
  final Color accent;
  final bool dark;
  const _LivePresence({
    required this.roomCode,
    required this.accent,
    this.dark = false,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List>(
    stream: Supabase.instance.client
        .from('presence')
        .stream(primaryKey: ['id'])
        .eq('room_code', roomCode),
    builder: (_, snap) {
      final cutoff = DateTime.now().subtract(const Duration(seconds: 45));
      final count = (snap.data ?? []).where((r) {
        final lastSeen = DateTime.tryParse(r['last_seen'] as String? ?? '');
        return lastSeen != null && lastSeen.isAfter(cutoff);
      }).length;
      final online = count > 0;

      final dotColor = online
          ? const Color(0xFF10B981)
          : (dark
          ? Colors.white.withValues(alpha: 0.20)
          : Colors.black.withValues(alpha: 0.18));
      final textColor = dark
          ? Colors.white.withValues(alpha: 0.50)
          : Colors.black.withValues(alpha: 0.35);

      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PulseDot(active: online, color: dotColor),
          const SizedBox(width: 4),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: online ? accent : textColor,
            ),
          ),
        ],
      );
    },
    );
  }
}

// ════════════════════════════════════════════════════════════════
// MICRO BADGE
// ════════════════════════════════════════════════════════════════
class _MicroBadge extends StatelessWidget {
  final String emoji;
  final Color bg, border;
  const _MicroBadge(this.emoji, this.bg, this.border);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: border.withValues(alpha: 0.35)),
    ),
    child: EmojiText(emoji, style: const TextStyle(fontSize: 9.5)),
  );
}

// ════════════════════════════════════════════════════════════════
// DIAMOND PATTERN PAINTER — corak berlian tipis untuk kartu turnamen
// ════════════════════════════════════════════════════════════════
class _DiamondPatternPainter extends CustomPainter {
  final Color color;
  const _DiamondPatternPainter({this.color = const Color(0xFFF59E0B)});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.055)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    const step = 22.0;
    for (double x = -step; x < size.width + step; x += step) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        paint,
      );
      canvas.drawLine(
        Offset(x, 0),
        Offset(x - size.height, size.height),
        paint,
      );
    }

    // Glow sudut kanan atas — warna accent ruang
    canvas.drawCircle(
      Offset(size.width + 12, -12),
      40,
      Paint()
        ..color = color.withValues(alpha: 0.07)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
    );
  }

  @override
  bool shouldRepaint(covariant _DiamondPatternPainter old) => old.color != color;
}

// ════════════════════════════════════════════════════════════════
// PULSE DOT
// ════════════════════════════════════════════════════════════════
class _PulseDot extends StatefulWidget {
  final bool active;
  final Color color;
  const _PulseDot({required this.active, required this.color});
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _ring, _fade;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat();
    _ring = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOut));
    _fade = Tween<double>(
      begin: 0.60,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) {
      return Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      );
    }
    return SizedBox(
      width: 13,
      height: 13,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (_, __) => Container(
              width: 5 + _ring.value * 8,
              height: 5 + _ring.value * 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withValues(alpha: _fade.value * 0.32),
              ),
            ),
          ),
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: widget.color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: widget.color.withValues(alpha: 0.48),
                  blurRadius: 4,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}