// lib/widgets/tournament_waiting_screen.dart
//
// 🏟️ ARENA RUANG TUNGGU TURNAMEN — "War Room" Redesign v2
//
// Layout: ZERO SCROLL — semua muat dalam satu layar
//
//  ┌─────────────────────────────────────────┐
//  │  [🏆 ARENA] [Kategori·Kesulitan] [Edit] │  ← compact top bar
//  ├────────────────────┬────────────────────┤
//  │  PEMAIN (grid)     │  OBROLAN LIVE      │
//  │  ┌──┐ ┌──┐ ┌──┐   │  bubble bubble..   │
//  │  └──┘ └──┘ └──┘   │  bubble..          │
//  │  X/Y ✅ Siap       │                    │
//  │  Progress bar      │  [input]  [kirim]  │
//  ├────────────────────┴────────────────────┤
//  │  [👋 Tandai Siap]    [🚀 Mulai Turnamen]│  ← action bar
//  └─────────────────────────────────────────┘
//
// Props baru: messagesStream, onSendMessage (untuk obrolan)

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:guessinchat/app_theme.dart';

// ── Tema warna ruang tunggu ───────────────────────────────────
const _kRed    = Color(0xFFDC2626);
const _kRedDk  = Color(0xFF991B1B);
const _kYellow = Color(0xFFFBBF24);
const _kYellDk = Color(0xFFD97706);
const _kGreen  = Color(0xFF10B981);
const _kBg     = Color(0xFF130808);
const _kPanel  = Color(0x14FFFFFF);
const _kBorder = Color(0x1AFFFFFF);

// ══════════════════════════════════════════════════════════════
// WIDGET UTAMA
// ══════════════════════════════════════════════════════════════
class TournamentWaitingScreen extends StatefulWidget {
  final String roomCode;
  final String myName;
  final bool isHost;
  final bool isReady;
  final String nextCategory;
  final String nextDifficulty;
  final Stream<List<Map<String, dynamic>>> presenceStream;
  final VoidCallback onToggleReady;
  final VoidCallback? onStartTournament;
  final Future<void> Function(String category, String difficulty)?
  onUpdateTournamentInfo;

  // ── Obrolan ─────────────────────────────────────────────────
  /// Stream pesan obrolan; jika null, panel obrolan disembunyikan
  final Stream<List<Map<String, dynamic>>>? messagesStream;

  /// Callback kirim pesan; jika null, input dinonaktifkan
  final Future<void> Function(String text)? onSendMessage;

  const TournamentWaitingScreen({
    super.key,
    required this.roomCode,
    required this.myName,
    required this.isHost,
    required this.isReady,
    required this.nextCategory,
    required this.nextDifficulty,
    required this.presenceStream,
    required this.onToggleReady,
    this.onStartTournament,
    this.onUpdateTournamentInfo,
    this.messagesStream,
    this.onSendMessage,
  });

  @override
  State<TournamentWaitingScreen> createState() =>
      _TournamentWaitingScreenState();
}

class _TournamentWaitingScreenState extends State<TournamentWaitingScreen>
    with TickerProviderStateMixin {
  // ── Animasi ─────────────────────────────────────────────────
  late final AnimationController _fireCtrl;
  late final AnimationController _pulseCtrl;
  late final AnimationController _floatCtrl;
  late final AnimationController _readyPulseCtrl;

  // ── Chat ─────────────────────────────────────────────────────
  final TextEditingController _chatCtrl = TextEditingController();
  final ScrollController _chatScroll   = ScrollController();
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _fireCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2200))
      ..repeat();
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
    _floatCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2800))
      ..repeat(reverse: true);
    _readyPulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _fireCtrl.dispose();
    _pulseCtrl.dispose();
    _floatCtrl.dispose();
    _readyPulseCtrl.dispose();
    _chatCtrl.dispose();
    _chatScroll.dispose();
    super.dispose();
  }

  // ── Helpers presence ─────────────────────────────────────────
  Color _avatarColor(String name) {
    const cols = [
      Color(0xFFDC2626), Color(0xFFF59E0B), Color(0xFF10B981),
      Color(0xFF3B82F6), Color(0xFF8B5CF6), Color(0xFFEC4899),
      Color(0xFF14B8A6), Color(0xFFF97316),
    ];
    return cols[name.codeUnits.fold(0, (a, b) => a + b) % cols.length];
  }

  String _initials(String name) {
    final p = name.trim().split(' ');
    if (p.length >= 2) return '${p[0][0]}${p[1][0]}'.toUpperCase();
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  List<Map<String, dynamic>> _active(List<Map<String, dynamic>> list) {
    final cutoff = DateTime.now()
        .subtract(const Duration(seconds: 45))
        .toIso8601String();
    return list
        .where((r) => (r['last_seen'] as String? ?? '').compareTo(cutoff) >= 0)
        .toList();
  }

  bool _canStart(List<Map<String, dynamic>> active) =>
      active.length >= 2 && active.every((r) => r['is_ready'] == true);

  // ── Kirim chat ───────────────────────────────────────────────
  Future<void> _sendMessage() async {
    final text = _chatCtrl.text.trim();
    if (text.isEmpty || _isSending || widget.onSendMessage == null) return;
    setState(() => _isSending = true);
    _chatCtrl.clear();
    try {
      await widget.onSendMessage!(text);
      await Future.delayed(const Duration(milliseconds: 100));
      if (_chatScroll.hasClients) {
        _chatScroll.animateTo(
          _chatScroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: widget.presenceStream,
      builder: (context, snap) {
        final presenceList = snap.data ?? [];
        final active     = _active(presenceList);
        final readyCount = active.where((r) => r['is_ready'] == true).length;
        final totalCount = active.length;
        final canStart   = _canStart(active);

        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_kBg, Color(0xFF1E0808), Color(0xFF1A0D00)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Stack(children: [
            // ── Partikel api latar ──────────────────────────────
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _fireCtrl,
                builder: (_, __) => CustomPaint(
                  painter: _FireBgPainter(_fireCtrl.value),
                ),
              ),
            ),

            // ── Konten utama ────────────────────────────────────
            SafeArea(
              child: Column(children: [
                // ① TOP BAR — compact, semua info ada di sini
                _TopBar(
                  roomCode:   widget.roomCode,
                  category:   widget.nextCategory,
                  difficulty: widget.nextDifficulty,
                  isHost:     widget.isHost,
                  floatAnim:  _floatCtrl,
                  pulseAnim:  _pulseCtrl,
                  onEdit:     widget.isHost && widget.onUpdateTournamentInfo != null
                      ? () => _showEditSheet(context)
                      : null,
                ),

                // ② BODY — pemain (kiri/atas) + chat (kanan/bawah)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                    child: _buildBody(active, readyCount, totalCount),
                  ),
                ),

                // ③ ACTION BAR — siap + mulai
                _ActionBar(
                  isHost:     widget.isHost,
                  isReady:    widget.isReady,
                  canStart:   canStart,
                  readyCount: readyCount,
                  totalCount: totalCount,
                  pulseAnim:  _pulseCtrl,
                  onToggle:   () {
                    HapticFeedback.mediumImpact();
                    widget.onToggleReady();
                  },
                  onStart: canStart ? widget.onStartTournament : null,
                ),
              ]),
            ),
          ]),
        );
      },
    );
  }

  // ── Body: responsif landscape/portrait ───────────────────────
  Widget _buildBody(
      List<Map<String, dynamic>> active,
      int readyCount,
      int totalCount,
      ) {
    final size = MediaQuery.of(context).size;
    final isLandscape = size.width > size.height;

    final playersPane = _PlayersPane(
      players:    active,
      myName:     widget.myName,
      readyCount: readyCount,
      totalCount: totalCount,
      avatarColor: _avatarColor,
      initials:   _initials,
      pulseAnim:  _readyPulseCtrl,
    );

    final chatPane = _ChatPane(
      roomCode:       widget.roomCode,
      myName:         widget.myName,
      messagesStream: widget.messagesStream,
      chatCtrl:       _chatCtrl,
      scrollCtrl:     _chatScroll,
      isSending:      _isSending,
      canSend:        widget.onSendMessage != null,
      onSend:         _sendMessage,
    );

    if (isLandscape) {
      // Landscape: side-by-side 40/60
      return Row(children: [
        Expanded(flex: 40, child: playersPane),
        const SizedBox(width: 8),
        Expanded(flex: 60, child: chatPane),
      ]);
    } else {
      // Portrait: atas/bawah 40/60
      return Column(children: [
        Expanded(flex: 38, child: playersPane),
        const SizedBox(height: 8),
        Expanded(flex: 62, child: chatPane),
      ]);
    }
  }

  // ── Sheet edit info turnamen ─────────────────────────────────
  void _showEditSheet(BuildContext context) {
    String selCat  = widget.nextCategory.isNotEmpty ? widget.nextCategory : '🌍 Umum';
    String selDiff = widget.nextDifficulty.isNotEmpty ? widget.nextDifficulty : 'mudah';

    const cats = [
      '🌍 Umum', '🔬 Sains', '🎬 Hiburan', '⚽ Olahraga',
      '🏛️ Sejarah', '🇮🇩 Indonesia', '🍔 Makanan', '🌿 Alam',
      '🎮 Game', '💻 Teknologi', '🎵 Musik', '📚 Sastra',
      '🧠 Logika', '🌏 Geografi', '🎨 Seni', '🚀 Luar Angkasa',
    ];
    const diffs = [
      ('mudah',  '⭐', 'Mudah',  Color(0xFF10B981)),
      ('sedang', '⚡', 'Sedang', Color(0xFFF59E0B)),
      ('sulit',  '🔥', 'Sulit',  Color(0xFFEF4444)),
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setM) => Container(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.78),
          decoration: const BoxDecoration(
            color: Color(0xFF1C1212),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: Color(0x30FFFFFF)),
              left: BorderSide(color: Color(0x18FFFFFF)),
              right: BorderSide(color: Color(0x18FFFFFF)),
            ),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 12),
            Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 14),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Row(children: [
                Text('🏆', style: TextStyle(fontSize: 20)),
                SizedBox(width: 8),
                Text('Atur Turnamen Berikutnya',
                    style: TextStyle(fontSize: 15,
                        fontWeight: FontWeight.w800, color: Colors.white)),
              ]),
            ),
            Flexible(child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              children: [
                // Kesulitan
                _SheetLabel('KESULITAN'),
                const SizedBox(height: 8),
                Row(children: diffs.map((d) => Expanded(child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setM(() => selDiff = d.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 130),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: selDiff == d.$1
                            ? d.$4.withValues(alpha: 0.20) : Colors.white10,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: selDiff == d.$1 ? d.$4 : Colors.transparent,
                            width: 2),
                      ),
                      child: Column(children: [
                        Text(d.$2, style: const TextStyle(fontSize: 22)),
                        const SizedBox(height: 4),
                        Text(d.$3, style: TextStyle(fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: selDiff == d.$1 ? d.$4 : Colors.white54)),
                      ]),
                    ),
                  ),
                ))).toList()),
                const SizedBox(height: 16),

                // Kategori
                _SheetLabel('KATEGORI'),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8,
                  children: cats.map((cat) {
                    final sel = cat == selCat;
                    return GestureDetector(
                      onTap: () => setM(() => selCat = cat),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 130),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: sel
                              ? _kYellow.withValues(alpha: 0.18)
                              : Colors.white10,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: sel
                                  ? _kYellow.withValues(alpha: 0.6)
                                  : Colors.transparent),
                        ),
                        child: Text(cat, style: TextStyle(fontSize: 12,
                            fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                            color: sel ? _kYellow : Colors.white70)),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),

                // Simpan
                GestureDetector(
                  onTap: () {
                    Navigator.pop(ctx);
                    widget.onUpdateTournamentInfo?.call(selCat, selDiff);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          colors: [_kYellDk, _kYellow]),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(
                          color: _kYellDk.withValues(alpha: 0.6),
                          blurRadius: 0, offset: const Offset(0, 4))],
                    ),
                    child: const Center(
                      child: Text('✅ Simpan',
                          style: TextStyle(fontSize: 15,
                              fontWeight: FontWeight.w800, color: Colors.white)),
                    ),
                  ),
                ),
              ],
            )),
          ]),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// ① TOP BAR — compact header dengan semua info
// ══════════════════════════════════════════════════════════════
class _TopBar extends StatelessWidget {
  final String roomCode, category, difficulty;
  final bool isHost;
  final Animation<double> floatAnim, pulseAnim;
  final VoidCallback? onEdit;

  const _TopBar({
    required this.roomCode,
    required this.category,
    required this.difficulty,
    required this.isHost,
    required this.floatAnim,
    required this.pulseAnim,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final (String diffEmoji, Color diffColor) = switch (difficulty) {
      'sulit'  => ('🔥', const Color(0xFFEF4444)),
      'sedang' => ('⚡', const Color(0xFFF59E0B)),
      _        => ('⭐', const Color(0xFF10B981)),
    };

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: _kYellow.withValues(alpha: 0.08),
            blurRadius: 20, spreadRadius: -4,
          ),
        ],
      ),
      child: Row(children: [
        // Trophy mengambang kecil
        AnimatedBuilder(
          animation: floatAnim,
          builder: (_, child) => Transform.translate(
            offset: Offset(0, -2 + floatAnim.value * 3),
            child: child,
          ),
          child: AnimatedBuilder(
            animation: pulseAnim,
            builder: (_, child) => Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                gradient: const RadialGradient(
                    colors: [Color(0xFFFBBF24), Color(0xFFD97706)]),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _kYellow.withValues(
                        alpha: 0.25 + pulseAnim.value * 0.25),
                    blurRadius: 12 + pulseAnim.value * 8,
                  ),
                ],
              ),
              child: const Center(
                  child: Text('🏆', style: TextStyle(fontSize: 18))),
            ),
          ),
        ),

        const SizedBox(width: 10),

        // Judul + kode ruangan
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('ARENA TURNAMEN',
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w900,
                  color: Colors.white, letterSpacing: 1.2)),
          Text('Kode: $roomCode',
              style: TextStyle(
                  fontSize: 10, fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.45),
                  letterSpacing: 0.5)),
        ]),

        const Spacer(),

        // Info kategori + difficulty
        GestureDetector(
          onTap: onEdit,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: _kYellow.withValues(alpha: 0.25), width: 1),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(
                category.isNotEmpty
                    ? category.split(' ').first
                    : '❓',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(width: 6),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  category.isNotEmpty
                      ? category.split(' ').skip(1).join(' ')
                      : 'Belum diset',
                  style: TextStyle(
                      fontSize: 10, fontWeight: FontWeight.w700,
                      color: Colors.white.withValues(alpha: 0.80)),
                ),
                Row(children: [
                  Text(diffEmoji, style: const TextStyle(fontSize: 9)),
                  const SizedBox(width: 3),
                  Text(
                    difficulty[0].toUpperCase() + difficulty.substring(1),
                    style: TextStyle(
                        fontSize: 9, fontWeight: FontWeight.w700,
                        color: diffColor),
                  ),
                ]),
              ]),
              if (isHost && onEdit != null) ...[
                const SizedBox(width: 6),
                Icon(Icons.edit_rounded,
                    size: 12, color: _kYellow.withValues(alpha: 0.60)),
              ],
            ]),
          ),
        ),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// ② PEMAIN PANE — grid avatar + progress siap
// ══════════════════════════════════════════════════════════════
class _PlayersPane extends StatelessWidget {
  final List<Map<String, dynamic>> players;
  final String myName;
  final int readyCount, totalCount;
  final Color Function(String) avatarColor;
  final String Function(String) initials;
  final Animation<double> pulseAnim;

  const _PlayersPane({
    required this.players,
    required this.myName,
    required this.readyCount,
    required this.totalCount,
    required this.avatarColor,
    required this.initials,
    required this.pulseAnim,
  });

  @override
  Widget build(BuildContext context) {
    final allReady = totalCount >= 2 && readyCount == totalCount;
    final progress = totalCount > 0 ? readyCount / totalCount : 0.0;

    return Container(
      decoration: BoxDecoration(
        color: _kPanel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kBorder, width: 1.2),
      ),
      child: Column(children: [
        // Header pemain
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Row(children: [
            const Text('👥',
                style: TextStyle(fontSize: 14)),
            const SizedBox(width: 6),
            const Text('Pemain',
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w800,
                    color: Colors.white)),
            const Spacer(),
            // Badge siap X/Y
            AnimatedBuilder(
              animation: pulseAnim,
              builder: (_, __) => Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: allReady
                      ? _kGreen.withValues(
                      alpha: 0.15 + pulseAnim.value * 0.10)
                      : Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: allReady
                        ? _kGreen.withValues(alpha: 0.5)
                        : Colors.white24,
                    width: 1,
                  ),
                  boxShadow: allReady
                      ? [
                    BoxShadow(
                      color: _kGreen.withValues(
                          alpha: 0.2 + pulseAnim.value * 0.15),
                      blurRadius: 8,
                    )
                  ]
                      : null,
                ),
                child: Text(
                  '$readyCount/$totalCount Siap',
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: allReady ? _kGreen : Colors.white54),
                ),
              ),
            ),
          ]),
        ),

        // Progress bar siap
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Stack(children: [
              Container(
                  height: 4,
                  color: Colors.white.withValues(alpha: 0.08)),
              AnimatedFractionallySizedBox(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
                widthFactor: progress.clamp(0.0, 1.0),
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: allReady
                          ? [_kGreen, const Color(0xFF34D399)]
                          : [_kYellDk, _kYellow],
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),

        const SizedBox(height: 8),
        const Divider(color: Color(0x14FFFFFF), height: 1),

        // Grid / list pemain
        Expanded(
          child: players.isEmpty
              ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('👻',
                    style: TextStyle(
                        fontSize: 28,
                        color: Colors.white
                            .withValues(alpha: 0.20))),
                const SizedBox(height: 6),
                Text('Belum ada pemain',
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.white
                            .withValues(alpha: 0.30))),
              ],
            ),
          )
              : _PlayerGrid(
            players:    players,
            myName:     myName,
            avatarColor: avatarColor,
            initials:   initials,
          ),
        ),
      ]),
    );
  }
}

// ── Grid avatar pemain ─────────────────────────────────────────
class _PlayerGrid extends StatelessWidget {
  final List<Map<String, dynamic>> players;
  final String myName;
  final Color Function(String) avatarColor;
  final String Function(String) initials;

  const _PlayerGrid({
    required this.players,
    required this.myName,
    required this.avatarColor,
    required this.initials,
  });

  @override
  Widget build(BuildContext context) {
    // Gunakan Wrap agar otomatis wrap jika banyak pemain
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: players.map((p) {
          final name  = p['player_name'] as String? ?? '?';
          final ready = p['is_ready'] == true;
          final isMe  = name == myName;
          final col   = avatarColor(name);

          return _PlayerTile(
            name:  name,
            ready: ready,
            isMe:  isMe,
            color: col,
            initials: initials(name),
          );
        }).toList(),
      ),
    );
  }
}

class _PlayerTile extends StatefulWidget {
  final String name, initials;
  final bool ready, isMe;
  final Color color;

  const _PlayerTile({
    required this.name,
    required this.ready,
    required this.isMe,
    required this.color,
    required this.initials,
  });

  @override
  State<_PlayerTile> createState() => _PlayerTileState();
}

class _PlayerTileState extends State<_PlayerTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _scale = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _ctrl.forward();
  }

  @override
  void didUpdateWidget(covariant _PlayerTile old) {
    super.didUpdateWidget(old);
    if (old.ready != widget.ready) {
      _ctrl.forward(from: 0.6);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Color _darken(Color c) {
    final h = HSLColor.fromColor(c);
    return h.withLightness((h.lightness - 0.15).clamp(0.0, 1.0)).toColor();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        width: 72,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: widget.ready
              ? _kGreen.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: widget.isMe
                ? _kYellow.withValues(alpha: 0.55)
                : widget.ready
                ? _kGreen.withValues(alpha: 0.40)
                : Colors.white.withValues(alpha: 0.10),
            width: widget.isMe ? 1.8 : 1.0,
          ),
          boxShadow: widget.ready
              ? [
            BoxShadow(
              color: _kGreen.withValues(alpha: 0.15),
              blurRadius: 8, spreadRadius: -2,
            )
          ]
              : null,
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // Avatar stack dengan status indicator
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 38, height: 38,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [widget.color, _darken(widget.color)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  border: widget.isMe
                      ? Border.all(
                      color: _kYellow.withValues(alpha: 0.70),
                      width: 2)
                      : null,
                  boxShadow: [
                    BoxShadow(
                      color: widget.color.withValues(alpha: 0.35),
                      blurRadius: 8, offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(widget.initials,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w900,
                          color: Colors.white)),
                ),
              ),
              // Status dot
              Positioned(
                right: -2, bottom: -2,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 14, height: 14,
                  decoration: BoxDecoration(
                    color: widget.ready ? _kGreen : const Color(0xFF374151),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: const Color(0xFF1E0808), width: 2),
                    boxShadow: widget.ready
                        ? [
                      BoxShadow(
                        color: _kGreen.withValues(alpha: 0.5),
                        blurRadius: 4,
                      )
                    ]
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      widget.ready ? '✓' : '·',
                      style: TextStyle(
                          fontSize: widget.ready ? 7 : 10,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1.0),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Nama
          Text(
            widget.name,
            style: TextStyle(
                fontSize: 9,
                fontWeight:
                widget.isMe ? FontWeight.w800 : FontWeight.w600,
                color: widget.isMe
                    ? _kYellow
                    : Colors.white.withValues(alpha: 0.80)),
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            maxLines: 1,
          ),
          const SizedBox(height: 3),
          // Badge status
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Container(
              key: ValueKey(widget.ready),
              padding:
              const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: widget.ready
                    ? _kGreen.withValues(alpha: 0.20)
                    : Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                widget.ready ? '✅ Siap' : '⏳',
                style: TextStyle(
                    fontSize: 7.5,
                    fontWeight: FontWeight.w700,
                    color: widget.ready
                        ? _kGreen
                        : Colors.white.withValues(alpha: 0.35)),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// CHAT PANE — obrolan live ruang tunggu
// ══════════════════════════════════════════════════════════════
class _ChatPane extends StatelessWidget {
  final String roomCode, myName;
  final Stream<List<Map<String, dynamic>>>? messagesStream;
  final TextEditingController chatCtrl;
  final ScrollController scrollCtrl;
  final bool isSending, canSend;
  final VoidCallback onSend;

  const _ChatPane({
    required this.roomCode,
    required this.myName,
    required this.messagesStream,
    required this.chatCtrl,
    required this.scrollCtrl,
    required this.isSending,
    required this.canSend,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _kPanel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kBorder, width: 1.2),
      ),
      child: Column(children: [
        // Header chat
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
          child: Row(children: [
            Container(
              width: 8, height: 8,
              decoration: const BoxDecoration(
                  color: _kGreen, shape: BoxShape.circle,
                  boxShadow: [BoxShadow(
                      color: Color(0xFF10B981), blurRadius: 5)]),
            ),
            const SizedBox(width: 7),
            const Text('Obrolan Ruangan',
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w800,
                    color: Colors.white)),
            const Spacer(),
            Text('LIVE',
                style: TextStyle(
                    fontSize: 9, fontWeight: FontWeight.w900,
                    color: _kGreen.withValues(alpha: 0.80),
                    letterSpacing: 1.2)),
          ]),
        ),
        const Divider(color: Color(0x14FFFFFF), height: 1),

        // List pesan
        Expanded(
          child: messagesStream == null
              ? _NoChatPlaceholder()
              : StreamBuilder<List<Map<String, dynamic>>>(
            stream: messagesStream,
            builder: (ctx, snap) {
              final msgs = snap.data ?? [];
              if (msgs.isEmpty) {
                return _NoChatPlaceholder();
              }
              // Auto-scroll ke bawah saat ada pesan baru
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (scrollCtrl.hasClients) {
                  scrollCtrl.animateTo(
                    scrollCtrl.position.maxScrollExtent,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                  );
                }
              });
              return ListView.builder(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
                itemCount: msgs.length,
                itemBuilder: (_, i) => _ChatBubble(
                  msg:   msgs[i],
                  isMe:  (msgs[i]['sender'] as String? ?? '') == myName,
                ),
              );
            },
          ),
        ),

        // Input obrolan
        Container(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Color(0x14FFFFFF))),
          ),
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
          child: Row(children: [
            Expanded(
              child: Container(
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12)),
                ),
                child: TextField(
                  controller: chatCtrl,
                  enabled: canSend,
                  style: const TextStyle(
                      fontSize: 13, color: Colors.white),
                  decoration: InputDecoration(
                    hintText: canSend
                        ? 'Tulis pesan...'
                        : 'Obrolan tidak tersedia',
                    hintStyle: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.30)),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    isDense: true,
                  ),
                  onSubmitted: (_) => onSend(),
                  textInputAction: TextInputAction.send,
                  maxLines: 1,
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Tombol kirim
            GestureDetector(
              onTap: canSend ? onSend : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 38, height: 38,
                decoration: BoxDecoration(
                  gradient: canSend
                      ? const LinearGradient(
                      colors: [_kYellDk, _kYellow],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight)
                      : null,
                  color: canSend ? null : Colors.white12,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: canSend
                      ? [BoxShadow(
                      color: _kYellDk.withValues(alpha: 0.55),
                      blurRadius: 0,
                      offset: const Offset(0, 3))]
                      : null,
                ),
                child: Center(
                  child: isSending
                      ? const SizedBox(
                      width: 16, height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                      : Icon(Icons.send_rounded,
                      size: 16,
                      color: canSend
                          ? Colors.white
                          : Colors.white30),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _NoChatPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text('💬',
          style: TextStyle(
              fontSize: 26,
              color: Colors.white.withValues(alpha: 0.15))),
      const SizedBox(height: 6),
      Text('Belum ada obrolan',
          style: TextStyle(
              fontSize: 11,
              color: Colors.white.withValues(alpha: 0.25))),
      Text('Mulai percakapan!',
          style: TextStyle(
              fontSize: 10,
              color: Colors.white.withValues(alpha: 0.18))),
    ]),
  );
}

class _ChatBubble extends StatelessWidget {
  final Map<String, dynamic> msg;
  final bool isMe;

  const _ChatBubble({required this.msg, required this.isMe});

  @override
  Widget build(BuildContext context) {
    final sender = msg['sender'] as String? ?? '?';
    final text   = msg['text']   as String? ?? '';
    final isBot  = msg['is_bot'] == true;

    if (isBot) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        ),
        child: Row(children: [
          const Text('🤖', style: TextStyle(fontSize: 11)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text,
                style: TextStyle(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.50),
                    fontStyle: FontStyle.italic)),
          ),
        ]),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment:
        isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            // Avatar mini
            Container(
              width: 22, height: 22,
              margin: const EdgeInsets.only(right: 5, bottom: 2),
              decoration: BoxDecoration(
                color: _senderColor(sender),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  sender.isNotEmpty ? sender[0].toUpperCase() : '?',
                  style: const TextStyle(
                      fontSize: 9, fontWeight: FontWeight.w900,
                      color: Colors.white),
                ),
              ),
            ),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isMe
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                if (!isMe)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 2),
                    child: Text(sender,
                        style: TextStyle(
                            fontSize: 9, fontWeight: FontWeight.w700,
                            color: _senderColor(sender)
                                .withValues(alpha: 0.85))),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 6),
                  constraints: BoxConstraints(
                      maxWidth:
                      MediaQuery.of(context).size.width * 0.52),
                  decoration: BoxDecoration(
                    gradient: isMe
                        ? const LinearGradient(
                        colors: [_kYellDk, Color(0xFFB45309)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight)
                        : null,
                    color: isMe
                        ? null
                        : Colors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(12),
                      topRight: const Radius.circular(12),
                      bottomLeft: Radius.circular(isMe ? 12 : 3),
                      bottomRight: Radius.circular(isMe ? 3 : 12),
                    ),
                    boxShadow: isMe
                        ? [
                      BoxShadow(
                        color: _kYellDk.withValues(alpha: 0.30),
                        blurRadius: 0,
                        offset: const Offset(0, 2),
                      )
                    ]
                        : null,
                  ),
                  child: Text(text,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: isMe
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.85))),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _senderColor(String name) {
    const cols = [
      Color(0xFFDC2626), Color(0xFFF59E0B), Color(0xFF10B981),
      Color(0xFF3B82F6), Color(0xFF8B5CF6), Color(0xFFEC4899),
      Color(0xFF14B8A6), Color(0xFFF97316),
    ];
    return cols[name.codeUnits.fold(0, (a, b) => a + b) % cols.length];
  }
}

// ══════════════════════════════════════════════════════════════
// ③ ACTION BAR — tombol siap + mulai
// ══════════════════════════════════════════════════════════════
class _ActionBar extends StatelessWidget {
  final bool isHost, isReady, canStart;
  final int readyCount, totalCount;
  final Animation<double> pulseAnim;
  final VoidCallback onToggle;
  final VoidCallback? onStart;

  const _ActionBar({
    required this.isHost,
    required this.isReady,
    required this.canStart,
    required this.readyCount,
    required this.totalCount,
    required this.pulseAnim,
    required this.onToggle,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kBorder),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Pesan status untuk host
        if (isHost && !canStart)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  totalCount < 2
                      ? '⚠️  Butuh minimal 2 pemain untuk memulai'
                      : '⏳  Menunggu semua siap ($readyCount/$totalCount)',
                  style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.45),
                      fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),

        Row(children: [
          // Tombol siap/tidak
          Expanded(
            child: _ReadyBtn(isReady: isReady, onTap: onToggle),
          ),

          // Tombol mulai (hanya host)
          if (isHost) ...[
            const SizedBox(width: 10),
            Expanded(
              child: _StartBtn(
                  canStart: canStart,
                  pulseAnim: pulseAnim,
                  onTap: onStart),
            ),
          ],
        ]),
      ]),
    );
  }
}

class _ReadyBtn extends StatefulWidget {
  final bool isReady;
  final VoidCallback onTap;
  const _ReadyBtn({required this.isReady, required this.onTap});
  @override
  State<_ReadyBtn> createState() => _ReadyBtnState();
}

class _ReadyBtnState extends State<_ReadyBtn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 90));
    _scale = Tween<double>(begin: 1.0, end: 0.95)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }
  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) {
        _ctrl.reverse();
        widget.onTap();
      },
      onTapCancel: () => _ctrl.reverse(),
      child: AnimatedBuilder(
        animation: _scale,
        builder: (_, child) =>
            Transform.scale(scale: _scale.value, child: child),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          height: 50,
          decoration: BoxDecoration(
            gradient: widget.isReady
                ? const LinearGradient(
                colors: [Color(0xFF065F46), _kGreen],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight)
                : const LinearGradient(
                colors: [_kYellDk, _kYellow],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: widget.isReady
                    ? _kGreen.withValues(alpha: 0.45)
                    : _kYellDk.withValues(alpha: 0.55),
                blurRadius: 0,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: widget.isReady
                    ? _kGreen.withValues(alpha: 0.20)
                    : _kYellow.withValues(alpha: 0.25),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(widget.isReady ? '✅' : '👋',
                  style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
              Text(
                widget.isReady ? 'Siap!' : 'Tandai Siap',
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w800,
                    color: Colors.white),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _StartBtn extends StatefulWidget {
  final bool canStart;
  final Animation<double> pulseAnim;
  final VoidCallback? onTap;
  const _StartBtn(
      {required this.canStart,
        required this.pulseAnim,
        required this.onTap});
  @override
  State<_StartBtn> createState() => _StartBtnState();
}

class _StartBtnState extends State<_StartBtn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 90));
    _scale = Tween<double>(begin: 1.0, end: 0.95)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }
  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.canStart ? (_) => _ctrl.forward() : null,
      onTapUp: widget.canStart
          ? (_) {
        _ctrl.reverse();
        widget.onTap?.call();
        HapticFeedback.heavyImpact();
      }
          : null,
      onTapCancel: () => _ctrl.reverse(),
      child: AnimatedBuilder(
        animation: _scale,
        builder: (_, child) =>
            Transform.scale(scale: _scale.value, child: child),
        child: AnimatedBuilder(
          animation: widget.pulseAnim,
          builder: (_, child) => AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            height: 50,
            decoration: BoxDecoration(
              gradient: widget.canStart
                  ? const LinearGradient(
                  colors: [_kRedDk, _kRed],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight)
                  : null,
              color: widget.canStart ? null : Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
              border: widget.canStart
                  ? null
                  : Border.all(
                  color: Colors.white.withValues(alpha: 0.12)),
              boxShadow: widget.canStart
                  ? [
                BoxShadow(
                  color: _kRed.withValues(
                      alpha: 0.35 + widget.pulseAnim.value * 0.30),
                  blurRadius: 14 + widget.pulseAnim.value * 12,
                  offset: const Offset(0, 4),
                ),
                BoxShadow(
                  color: _kRedDk.withValues(alpha: 0.65),
                  blurRadius: 0,
                  offset: const Offset(0, 4),
                ),
              ]
                  : null,
            ),
            child: child,
          ),
          child: Center(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(widget.canStart ? '🚀' : '🔒',
                  style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
              Text(
                widget.canStart ? 'Mulai Turnamen!' : 'Belum Bisa',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: widget.canStart
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.28)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// FIRE BACKGROUND PAINTER
// ══════════════════════════════════════════════════════════════
class _FireBgPainter extends CustomPainter {
  final double t;
  static final _rng = math.Random(42);
  static final _particles = List.generate(32, (i) => _FP(_rng, i));

  const _FireBgPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in _particles) {
      final progress = (t * p.speed + p.phase) % 1.0;
      final py = 1.0 - progress;
      final px = p.x +
          math.sin(t * p.wobble * math.pi * 2 + p.phase * 3) * 0.025;
      final alpha = progress < 0.15
          ? (progress / 0.15) * p.maxAlpha
          : progress > 0.75
          ? ((1.0 - progress) / 0.25) * p.maxAlpha
          : p.maxAlpha;

      canvas.drawCircle(
        Offset(px.clamp(0.0, 1.0) * size.width, py * size.height),
        p.radius,
        Paint()
          ..color = p.color.withValues(alpha: alpha.clamp(0.0, 1.0))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
  }

  @override
  bool shouldRepaint(_FireBgPainter old) => old.t != t;
}

class _FP {
  final double x, phase, speed, wobble, radius, maxAlpha;
  final Color color;

  _FP(math.Random rng, int i)
      : x      = rng.nextDouble(),
        phase  = rng.nextDouble(),
        speed  = 0.06 + rng.nextDouble() * 0.10,
        wobble = 0.4 + rng.nextDouble() * 2.0,
        radius = 1.5 + rng.nextDouble() * 5.0,
        maxAlpha = 0.03 + rng.nextDouble() * 0.08,
        color = i % 4 == 0
            ? const Color(0xFFFBBF24)
            : i % 4 == 1
            ? const Color(0xFFDC2626)
            : i % 4 == 2
            ? const Color(0xFFF97316)
            : const Color(0xFFB45309);
}

// ══════════════════════════════════════════════════════════════
// SHEET LABEL HELPER
// ══════════════════════════════════════════════════════════════
class _SheetLabel extends StatelessWidget {
  final String text;
  const _SheetLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          fontSize: 10, fontWeight: FontWeight.w800,
          color: Colors.white38, letterSpacing: 1.2));
}

Color _darken(Color c, [double a = 0.15]) {
  final h = HSLColor.fromColor(c);
  return h.withLightness((h.lightness - a).clamp(0.0, 1.0)).toColor();
}