// lib/widgets/room_detail_sheet.dart
//
// Panel rincian arena v6 — Zero Scroll · Compact · Light Theme
// ══════════════════════════════════════════════════════════════
//
// LAYOUT (portrait, ~max-content ~65% layar):
//
//  ┌────────────────────────────────────┐
//  │  ▬▬  handle                        │
//  ├────────────────────────────────────┤
//  │  🎮  Nama Ruangan          [kode]  │  ← banner compact 1 baris
//  │      [Host] [Berkunci] [Turnamen]  │    badges
//  ├──────────────┬─────────────────────┤
//  │  🟢 2 Online │ 👑 NamaHost        │  ← 2-col stat row
//  ├──────────────┴─────────────────────┤
//  │  [meta grid: tipe · keamanan ·     │  ← compact 2×2 grid
//  │   kategori · dibuat]               │
//  ├────────────────────────────────────┤
//  │  📝 deskripsi (jika ada)          │  ← 1–2 baris max
//  ├────────────────────────────────────┤  ← conditional
//  │  🏆 Turnamen card (jika ada)      │
//  ├────────────────────────────────────┤
//  │  [••••••••] sandi field (animated) │  ← AnimatedSize
//  ├────────────────────────────────────┤
//  │  [  🚀 Masuk ke Arena Kuis!  ]     │  ← CTA utama
//  │  [  🗑 Hapus Ruangan        ]     │  ← host only
//  └────────────────────────────────────┘
//
// KEAMANAN SANDI:
//   1. _locked = true  → tombol disabled total (anti double-tap)
//   2. _isChecking     → TextField non-interaktif, spinner
//   3. widget.onEnter() HANYA dari _doEnter() setelah RPC ok
//   4. Host berkunci TETAP wajib memasukkan sandi
// ══════════════════════════════════════════════════════════════

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/room.dart';
import 'package:guessinchat/app_theme.dart';

enum RoomDetailMode { host, guest }

// ── Helpers ───────────────────────────────────────────────────
Color _hex(String hex) {
  try { return Color(int.parse(hex.replaceFirst('#', '0xFF'))); }
  catch (_) { return AppTheme.primary; }
}

Color _darken(Color c, [double a = 0.16]) {
  final h = HSLColor.fromColor(c);
  return h.withLightness((h.lightness - a).clamp(0.0, 1.0)).toColor();
}

Color _lighten(Color c, [double a = 0.10]) {
  final h = HSLColor.fromColor(c);
  return h.withLightness((h.lightness + a).clamp(0.0, 1.0)).toColor();
}

String _moodLabel(String mood) => switch (mood) {
  'competitive' => '🔥 Kompetitif',
  'study' => '🎓 Belajar',
  'random' => '🎲 Acak',
  'spooky' => '👻 Horor',
  'scifi' => '🚀 Sci-fi',
  _ => '🌊 Santai',
};

// ── Entry point ───────────────────────────────────────────────
Future<void> showRoomDetailSheet({
  required BuildContext context,
  required Room room,
  required RoomDetailMode mode,
  required VoidCallback onEnter,
  VoidCallback? onDelete,
}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    enableDrag: true,
    useSafeArea: true,
    builder: (sheetContext) {
      final size = MediaQuery.sizeOf(sheetContext);
      final isDesktop = size.width >= 960;
      final maxWidth = isDesktop ? size.width.clamp(520.0, 720.0).toDouble() : double.infinity;
      final maxHeight = isDesktop ? size.height * 0.86 : size.height * 0.92;

      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
        child: Align(
        alignment: isDesktop ? Alignment.center : Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: RoomDetailSheet(
              room: room,
              accent: _hex(room.roomColor),
              mode: mode,
              onEnter: onEnter,
              onDelete: onDelete,
            ),
          ),
        ),
      ),
      );
    },
  );
}

// ══════════════════════════════════════════════════════════════
// WIDGET UTAMA
// ══════════════════════════════════════════════════════════════
class RoomDetailSheet extends StatefulWidget {
  final Room room;
  final Color accent;
  final RoomDetailMode mode;
  final VoidCallback onEnter;
  final VoidCallback? onDelete;

  const RoomDetailSheet({
    super.key,
    required this.room,
    required this.accent,
    required this.mode,
    required this.onEnter,
    this.onDelete,
  });

  @override
  State<RoomDetailSheet> createState() => _RoomDetailSheetState();
}

class _RoomDetailSheetState extends State<RoomDetailSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  late final Animation<double>   _fade;
  late final Animation<Offset>   _slide;

  final _pwCtrl    = TextEditingController();
  bool _showPw     = false;
  bool _isChecking = false;
  bool _locked     = false;
  bool _pwError    = false;
  bool _pwVisible  = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 320));
    _fade  = CurvedAnimation(parent: _anim, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));
    _anim.forward();
  }

  @override
  void dispose() { _anim.dispose(); _pwCtrl.dispose(); super.dispose(); }

  Room  get room   => widget.room;
  Color get accent => widget.accent;
  bool  get isHost => widget.mode == RoomDetailMode.host;
  Color get dark   => _darken(accent);
  Color get light  => _lighten(accent);

  // ── Password logic ──────────────────────────────────────────
  void _handleEnterTap() {
    if (_locked || _isChecking) return;
    if (room.hasPassword) {
      if (!_showPw) {
        setState(() { _showPw = true; _pwError = false; });
      } else {
        _submitPassword();
      }
      return;
    }
    _doEnter();
  }

  Future<void> _submitPassword() async {
    final input = _pwCtrl.text.trim();
    if (input.isEmpty) { setState(() => _pwError = true); return; }
    if (_isChecking || _locked) return;
    setState(() { _isChecking = true; _locked = true; _pwError = false; });
    try {
      final ok = await Supabase.instance.client.rpc(
        'check_room_password',
        params: {'p_room_code': room.code, 'p_password': input},
      );
      if (!mounted) return;
      if (ok == true) {
        _doEnter();
      } else {
        setState(() {
          _isChecking = false; _locked = false;
          _pwError = true; _pwCtrl.clear();
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() { _isChecking = false; _locked = false; _pwError = true; });
    }
  }

  void _doEnter() => widget.onEnter();

  void _cancelPw() {
    if (_isChecking) return;
    setState(() { _showPw = false; _pwError = false; _pwCtrl.clear(); });
  }

  void _copyCode() {
    Clipboard.setData(ClipboardData(text: room.code));
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        const Text('📋', style: TextStyle(fontSize: 15)),
        const SizedBox(width: 8),
        Text('Kode arena ${room.code} disalin!',
            style: const TextStyle(fontWeight: FontWeight.w700)),
      ]),
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppTheme.textDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      duration: const Duration(milliseconds: 1600),
    ));
  }

  // ── BUILD ───────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final hasDesc  = room.description.isNotEmpty;
    final hasTrn   = room.isTournamentRoom;
    final showDel  = isHost && widget.onDelete != null;

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: Padding(
          padding: EdgeInsets.only(
              bottom: 0),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.background,
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(26)),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 28, offset: const Offset(0, -4)),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [

                  // ── Handle ─────────────────────────────────
                  _Handle(accent: accent),

                  // ── Banner header ──────────────────────────
                  _Banner(
                    room: room,
                    accent: accent,
                    dark: dark,
                    light: light,
                    isHost: isHost,
                    onCopyCode: _copyCode,
                  ),

                  // ── Stats row: online + host ───────────────
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                    child: _StatsRow(room: room, accent: accent),
                  ),

                  // ── Meta grid: 2×2 info tiles ─────────────
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                    child: _MetaGrid(room: room, accent: accent, dark: dark),
                  ),

                  // ── Deskripsi (optional, max 2 baris) ─────
                  if (hasDesc)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                      child: _DescRow(text: room.description, accent: accent),
                    ),

                  // ── Turnamen card (compact, no scroll) ────
                  if (hasTrn)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                      child: _TournamentStrip(
                          room: room, accent: accent, dark: dark),
                    ),

                  // ── Password field (animated) ──────────────
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: _showPw
                        ? Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                      child: _PwField(
                        ctrl: _pwCtrl,
                        accent: accent,
                        dark: dark,
                        isChecking: _isChecking,
                        hasError: _pwError,
                        visible: _pwVisible,
                        onToggleVisible: () =>
                            setState(() => _pwVisible = !_pwVisible),
                        onSubmit: _submitPassword,
                        onCancel: _isChecking ? null : _cancelPw,
                      ),
                    )
                        : const SizedBox.shrink(),
                  ),

                  // ── CTA masuk ────────────────────────────
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                        14, 12, 14, showDel ? 6 : 14),
                    child: _EnterButton(
                      label: _isChecking
                          ? 'Memverifikasi...'
                          : _showPw
                          ? 'Konfirmasi & Masuk'
                          : room.hasPassword
                          ? 'Masukkan Sandi'
                          : isHost
                          ? 'Masuk sebagai Host'
                          : 'Masuk ke Arena Kuis!',
                      icon: _showPw
                          ? Icons.check_circle_rounded
                          : room.hasPassword
                          ? Icons.lock_rounded
                          : isHost
                          ? Icons.login_rounded
                          : Icons.sports_esports_rounded,
                      accent: accent,
                      dark: dark,
                      isLoading: _isChecking,
                      onTap: (_locked || _isChecking) ? null : _handleEnterTap,
                    ),
                  ),

                  // ── Hapus ruangan (host only) ────────────
                  if (showDel)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                      child: _DeleteButton(onDelete: widget.onDelete!),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// HANDLE
// ══════════════════════════════════════════════════════════════
class _Handle extends StatelessWidget {
  final Color accent;
  const _Handle({required this.accent});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 4),
    child: Center(
      child: Container(
        width: 38, height: 4,
        decoration: BoxDecoration(
          gradient: LinearGradient(
              colors: [_lighten(accent, 0.12), _darken(accent, 0.08)]),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    ),
  );
}

// ══════════════════════════════════════════════════════════════
// BANNER — ikon + nama + badges dalam 1 baris compact
// ══════════════════════════════════════════════════════════════
class _Banner extends StatelessWidget {
  final Room room;
  final Color accent, dark, light;
  final bool isHost;
  final VoidCallback onCopyCode;

  const _Banner({
    required this.room,
    required this.accent,
    required this.dark,
    required this.light,
    required this.isHost,
    required this.onCopyCode,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 4, 14, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            accent.withValues(alpha: 0.10),
            accent.withValues(alpha: 0.04),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.20), width: 1.5),
      ),
      clipBehavior: Clip.hardEdge,
      child: Stack(children: [
        // Corak berlian untuk turnamen
        if (room.isTournamentRoom)
          Positioned.fill(child: CustomPaint(
              painter: _DiamondPainter(color: accent))),

        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [

          // Ikon ruangan — glossy compact
          Container(
            width: 52, height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: [light, dark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                    color: dark.withValues(alpha: 0.40),
                    blurRadius: 0, offset: const Offset(0, 3)),
                BoxShadow(
                    color: accent.withValues(alpha: 0.20),
                    blurRadius: 10, offset: const Offset(0, 4)),
              ],
            ),
            child: Stack(children: [
              Positioned(top: 0, left: 0, right: 0,
                child: Container(
                  height: 18,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      Colors.white.withValues(alpha: 0.30),
                      Colors.white.withValues(alpha: 0.0),
                    ], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                    borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(15)),
                  ),
                ),
              ),
              Center(child: Text(room.roomIcon,
                  style: const TextStyle(fontSize: 26))),
              // 🏆 badge turnamen
              if (room.isTournamentRoom)
                Positioned(right: -3, bottom: -3,
                  child: Container(
                    width: 18, height: 18,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          colors: [Color(0xFFFDE68A), Color(0xFFF59E0B)]),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: const Center(
                        child: Text('🏆', style: TextStyle(fontSize: 9))),
                  ),
                ),
            ]),
          ),

          const SizedBox(width: 12),

          // Nama + badges
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(room.name,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w900,
                      color: AppTheme.textPrimary, letterSpacing: -0.4,
                      height: 1.2),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Wrap(spacing: 5, runSpacing: 4, children: [
                  // Kode — bisa dikopi
                  GestureDetector(
                    onTap: onCopyCode,
                    child: _Chip(
                      label: room.code,
                      icon: Icons.tag_rounded,
                      trailing: Icons.copy_all_rounded,
                      color: accent,
                      solid: true,
                    ),
                  ),
                  if (room.hasPassword)
                    const _Chip(
                      label: 'Berkunci',
                      icon: Icons.lock_rounded,
                      color: AppTheme.warningAmber,
                    ),
                  _Chip(
                    label: isHost ? '👑 Host' : '🎮 Tamu',
                    color: isHost
                        ? AppTheme.warningAmber
                        : AppTheme.textSecondary,
                    solid: isHost,
                  ),
                  _Chip(
                    label: _moodLabel(room.roomMood),
                    color: accent,
                  ),
                  if (room.roomMode == 'duel')
                    const _Chip(
                      label: '⚔️ Duel 1v1',
                      color: AppTheme.error,
                    ),
                  if (room.powerupsEnabled)
                    const _Chip(
                      label: '⚡ Power-up',
                      color: AppTheme.primary,
                    ),
                  if (room.spectatorsEnabled)
                    const _Chip(
                      label: '👁 Spectator',
                      color: AppTheme.textSecondary,
                    ),
                ]),
              ],
            ),
          ),
        ]),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// STATS ROW — online count + host, 2 kolom sejajar
// ══════════════════════════════════════════════════════════════
class _StatsRow extends StatelessWidget {
  final Room room;
  final Color accent;
  const _StatsRow({required this.room, required this.accent});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: Supabase.instance.client
          .from('presence')
          .stream(primaryKey: ['id'])
          .eq('room_code', room.code),
      builder: (_, snap) {
        final cutoff = DateTime.now().subtract(const Duration(seconds: 45));
        final count = (snap.data ?? []).where((r) {
          final lastSeen = DateTime.tryParse(r['last_seen'] as String? ?? '');
          return lastSeen != null && lastSeen.isAfter(cutoff);
        }).length;
        final online = count > 0;

        return Row(children: [
          Expanded(child: _StatTile(
            emoji: online ? '🟢' : '💤',
            value: online ? '$count Pemain' : 'Kosong',
            label: 'Sedang online',
            valueColor: online ? AppTheme.online : AppTheme.textHint,
            accent: online ? AppTheme.online : AppTheme.textHint,
          )),
          if (room.hostName.isNotEmpty) ...[
            const SizedBox(width: 8),
            Expanded(child: _StatTile(
              emoji: '👑',
              value: room.hostName,
              label: 'Host ruangan',
              valueColor: accent,
              accent: accent,
            )),
          ],
        ]);
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  final String emoji, value, label;
  final Color valueColor, accent;
  const _StatTile({
    required this.emoji,
    required this.value,
    required this.label,
    required this.valueColor,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: accent.withValues(alpha: 0.16), width: 1.2),
      boxShadow: [
        BoxShadow(color: accent.withValues(alpha: 0.07),
            blurRadius: 6, offset: const Offset(0, 2)),
        BoxShadow(color: _darken(accent).withValues(alpha: 0.10),
            blurRadius: 0, offset: const Offset(0, 2)),
      ],
    ),
    child: Row(children: [
      Text(emoji, style: const TextStyle(fontSize: 18)),
      const SizedBox(width: 8),
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value,
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800,
                  color: valueColor, height: 1.1),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(label,
              style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600,
                  color: AppTheme.textHint)),
        ],
      )),
    ]),
  );
}

// ══════════════════════════════════════════════════════════════
// META GRID — 2×2 compact tiles: tipe · keamanan · kategori · dibuat
// ══════════════════════════════════════════════════════════════
class _MetaGrid extends StatelessWidget {
  final Room room;
  final Color accent, dark;
  const _MetaGrid({required this.room, required this.accent,
    required this.dark});

  @override
  Widget build(BuildContext context) {
    final hasCat   = (room.preferredCategory ?? '').isNotEmpty
        && !room.isTournamentRoom;
    final created  = room.createdAt;
    final diff     = DateTime.now().difference(created);
    final ageStr   = diff.inMinutes < 60
        ? '${diff.inMinutes}m lalu'
        : diff.inHours < 24
        ? '${diff.inHours}j lalu'
        : '${diff.inDays}h lalu';

    final items = <_MetaItem>[
      _MetaItem(
        icon: room.isTournamentRoom
            ? Icons.emoji_events_rounded
            : Icons.chat_bubble_rounded,
        label: 'Tipe',
        value: room.isTournamentRoom ? 'Turnamen' : 'Ruang Biasa',
        color: room.isTournamentRoom
            ? const Color(0xFFB45309)
            : accent,
      ),
      _MetaItem(
        icon: room.hasPassword
            ? Icons.lock_rounded
            : Icons.lock_open_rounded,
        label: 'Keamanan',
        value: room.hasPassword ? 'Berkunci 🔒' : 'Terbuka',
        color: room.hasPassword
            ? const Color(0xFFD97706)
            : AppTheme.online,
      ),
      if (hasCat)
        _MetaItem(
          icon: Icons.category_rounded,
          label: 'Kategori',
          value: room.preferredCategory!,
          color: AppTheme.slateIndigo,
        )
      else
        _MetaItem(
          icon: Icons.tag_rounded,
          label: 'Kode',
          value: room.code,
          color: accent,
          mono: true,
        ),
      _MetaItem(
        icon: Icons.access_time_rounded,
        label: 'Dibuat',
        value: ageStr,
        color: AppTheme.textSecondary,
      ),
    ];

    // 2 baris × 2 kolom
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(children: [
          _MetaTile(item: items[0], accent: accent),
          const SizedBox(width: 8),
          _MetaTile(item: items[1], accent: accent),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          _MetaTile(item: items[2], accent: accent),
          const SizedBox(width: 8),
          _MetaTile(item: items[3], accent: accent),
        ]),
      ],
    );
  }
}

class _MetaItem {
  final IconData icon;
  final String label, value;
  final Color color;
  final bool mono;
  const _MetaItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.mono = false,
  });
}

class _MetaTile extends StatelessWidget {
  final _MetaItem item;
  final Color accent;
  const _MetaTile({required this.item, required this.accent});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
            color: item.color.withValues(alpha: 0.15), width: 1.1),
        boxShadow: [
          BoxShadow(color: item.color.withValues(alpha: 0.06),
              blurRadius: 5, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(children: [
        Container(
          width: 28, height: 28,
          decoration: BoxDecoration(
            color: item.color.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(item.icon, size: 14, color: item.color),
        ),
        const SizedBox(width: 8),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(item.label,
              style: const TextStyle(fontSize: 9.5,
                  fontWeight: FontWeight.w600, color: AppTheme.textHint),
            ),
            Text(item.value,
              style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: item.color,
                  fontFamily: item.mono ? 'monospace' : null,
                  letterSpacing: item.mono ? 0.8 : 0),
              maxLines: 1, overflow: TextOverflow.ellipsis,
            ),
          ],
        )),
      ]),
    ),
  );
}

// ══════════════════════════════════════════════════════════════
// DESC ROW — deskripsi 1 baris horizontal (no scroll)
// ══════════════════════════════════════════════════════════════
class _DescRow extends StatelessWidget {
  final String text;
  final Color accent;
  const _DescRow({required this.text, required this.accent});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: accent.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: accent.withValues(alpha: 0.15), width: 1.1),
    ),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(Icons.chat_bubble_outline_rounded,
          size: 13, color: accent.withValues(alpha: 0.65)),
      const SizedBox(width: 8),
      Expanded(
        child: Text(text,
          style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary,
              height: 1.4, fontWeight: FontWeight.w500),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ]),
  );
}

// ══════════════════════════════════════════════════════════════
// TOURNAMENT STRIP — info turnamen dalam 1 baris horizontal
// ══════════════════════════════════════════════════════════════
class _TournamentStrip extends StatelessWidget {
  final Room room;
  final Color accent, dark;
  static const _kGold   = Color(0xFFF59E0B);
  static const _kGoldDk = Color(0xFFB45309);

  const _TournamentStrip({
    required this.room,
    required this.accent,
    required this.dark,
  });

  @override
  Widget build(BuildContext context) {
    final total    = room.tournamentTotal.clamp(1, 9999);
    final current  = room.tournamentCurrent;
    final progress = (current / total).clamp(0.0, 1.0);
    final isActive = room.tournamentMode;
    final hasCat   = room.nextTournamentCategory.isNotEmpty;
    final hasDiff  = room.nextTournamentDifficulty.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: accent.withValues(alpha: 0.25), width: 1.5),
        boxShadow: [
          BoxShadow(color: dark.withValues(alpha: 0.12),
              blurRadius: 0, offset: const Offset(0, 2)),
          BoxShadow(color: accent.withValues(alpha: 0.06),
              blurRadius: 8, offset: const Offset(0, 3)),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: Stack(children: [
        Positioned.fill(child: CustomPaint(
            painter: _DiamondPainter(color: accent))),

        Column(mainAxisSize: MainAxisSize.min, children: [

          // Baris atas: badge + status + progress count
          Row(children: [
            // Badge turnamen emas
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFFFDE68A), _kGold],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(8),
                boxShadow: [BoxShadow(
                    color: _kGoldDk.withValues(alpha: 0.30),
                    blurRadius: 0, offset: const Offset(0, 2))],
              ),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Text('🏆', style: TextStyle(fontSize: 10)),
                SizedBox(width: 4),
                Text('TURNAMEN',
                    style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900,
                        color: Colors.white, letterSpacing: 0.6)),
              ]),
            ),
            const SizedBox(width: 6),
            // LIVE badge
            if (isActive)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [accent, dark],
                      begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [BoxShadow(
                      color: dark.withValues(alpha: 0.30),
                      blurRadius: 0, offset: const Offset(0, 2))],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 5, height: 5,
                      decoration: const BoxDecoration(
                          color: Colors.white, shape: BoxShape.circle)),
                  const SizedBox(width: 4),
                  const Text('LIVE',
                      style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900,
                          color: Colors.white, letterSpacing: 0.6)),
                ]),
              ),
            const Spacer(),
            // Progress count
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: accent.withValues(alpha: 0.18)),
              ),
              child: Text('$current/$total soal',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800,
                    color: dark),
              ),
            ),
          ]),

          // Kategori + kesulitan (jika ada)
          if (hasCat || hasDiff) ...[
            const SizedBox(height: 9),
            Row(children: [
              if (hasCat)
                Expanded(child: _TrnTile(
                  emoji: _catEmoji(room.nextTournamentCategory),
                  label: 'Kategori',
                  value: _catName(room.nextTournamentCategory),
                  accent: accent, dark: dark,
                )),
              if (hasCat && hasDiff)
                const SizedBox(width: 8),
              if (hasDiff)
                Expanded(child: _TrnTile(
                  emoji: _diffEmoji(room.nextTournamentDifficulty),
                  label: 'Kesulitan',
                  value: _diffName(room.nextTournamentDifficulty),
                  accent: _kGold, dark: _kGoldDk,
                )),
            ]),
          ],

          // Progress bar
          const SizedBox(height: 9),
          Row(children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: Stack(children: [
                  Container(height: 8,
                      color: accent.withValues(alpha: 0.10)),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: progress),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => FractionallySizedBox(
                      widthFactor: v,
                      child: Container(
                        height: 8,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                              colors: [_lighten(accent, 0.08), dark]),
                          boxShadow: [BoxShadow(
                              color: accent.withValues(alpha: 0.40),
                              blurRadius: 4, offset: const Offset(0, 1))],
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(width: 8),
            Text('${(progress * 100).round()}%',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800,
                  color: dark),
            ),
          ]),
        ]),
      ]),
    );
  }
}

class _TrnTile extends StatelessWidget {
  final String emoji, label, value;
  final Color accent, dark;
  const _TrnTile({required this.emoji, required this.label,
    required this.value, required this.accent, required this.dark});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: accent.withValues(alpha: 0.07),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: accent.withValues(alpha: 0.20)),
    ),
    child: Row(children: [
      Text(emoji, style: const TextStyle(fontSize: 16)),
      const SizedBox(width: 7),
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800,
                  color: dark)),
          Text(label,
              style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600,
                  color: accent.withValues(alpha: 0.70))),
        ],
      )),
    ]),
  );
}

// Tournament helpers
String _catEmoji(String cat) =>
    cat.isNotEmpty ? cat.trim().split(' ').first : '📚';
String _catName(String cat) {
  if (cat.isEmpty) return '';
  final parts = cat.trim().split(' ');
  return parts.length > 1 ? parts.skip(1).join(' ') : cat;
}
String _diffEmoji(String k) {
  switch (k) {
    case 'mudah':  return '😊';
    case 'sedang': return '🤔';
    case 'sulit':  return '🔥';
    default:       return '❓';
  }
}
String _diffName(String k) {
  switch (k) {
    case 'mudah':  return 'Mudah';
    case 'sedang': return 'Sedang';
    case 'sulit':  return 'Sulit';
    default:       return k;
  }
}

// ══════════════════════════════════════════════════════════════
// DIAMOND PATTERN PAINTER
// ══════════════════════════════════════════════════════════════
class _DiamondPainter extends CustomPainter {
  final Color color;
  const _DiamondPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    const step = 20.0;
    for (double x = -step; x < size.width + step; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), paint);
      canvas.drawLine(Offset(x, 0), Offset(x - size.height, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DiamondPainter old) => old.color != color;
}

// ══════════════════════════════════════════════════════════════
// CHIP BADGE
// ══════════════════════════════════════════════════════════════
class _Chip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final IconData? trailing;
  final Color color;
  final bool solid;

  const _Chip({
    required this.label,
    required this.color,
    this.icon,
    this.trailing,
    this.solid = false,
  });

  @override
  Widget build(BuildContext context) {
    final dark = _darken(color, 0.14);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        gradient: solid
            ? LinearGradient(colors: [color, dark],
            begin: Alignment.topLeft, end: Alignment.bottomRight)
            : null,
        color: solid ? null : color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(9),
        border: solid
            ? null
            : Border.all(color: color.withValues(alpha: 0.28), width: 1.1),
        boxShadow: solid
            ? [BoxShadow(color: dark.withValues(alpha: 0.40),
            blurRadius: 0, offset: const Offset(0, 2))]
            : null,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 10, color: solid ? Colors.white : color),
          const SizedBox(width: 3),
        ],
        Text(label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800,
                color: solid ? Colors.white : color)),
        if (trailing != null) ...[
          const SizedBox(width: 3),
          Icon(trailing, size: 9,
              color: (solid ? Colors.white : color).withValues(alpha: 0.65)),
        ],
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// PASSWORD FIELD
// ══════════════════════════════════════════════════════════════
class _PwField extends StatelessWidget {
  final TextEditingController ctrl;
  final Color accent, dark;
  final bool isChecking, hasError, visible;
  final VoidCallback onToggleVisible, onSubmit;
  final VoidCallback? onCancel;

  const _PwField({
    required this.ctrl,
    required this.accent,
    required this.dark,
    required this.isChecking,
    required this.hasError,
    required this.visible,
    required this.onToggleVisible,
    required this.onSubmit,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final borderCol = hasError
        ? AppTheme.error.withValues(alpha: 0.5)
        : accent.withValues(alpha: 0.35);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Label
      Row(children: [
        Icon(hasError ? Icons.warning_amber_rounded : Icons.lock_rounded,
            size: 13, color: hasError ? AppTheme.error : accent),
        const SizedBox(width: 5),
        Text(
          hasError ? 'Sandi salah — coba lagi' : 'Masukkan kata sandi',
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700,
              color: hasError ? AppTheme.error : accent),
        ),
        if (onCancel != null) ...[
          const Spacer(),
          GestureDetector(
            onTap: onCancel,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.close_rounded,
                  size: 12, color: AppTheme.textHint),
              const SizedBox(width: 3),
              const Text('Batal',
                  style: TextStyle(fontSize: 11.5,
                      color: AppTheme.textHint, fontWeight: FontWeight.w600)),
            ]),
          ),
        ],
      ]),
      const SizedBox(height: 7),

      // Field
      AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 50,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderCol, width: hasError ? 2.0 : 1.5),
          boxShadow: hasError
              ? [BoxShadow(color: AppTheme.error.withValues(alpha: 0.10),
              blurRadius: 10)]
              : [BoxShadow(color: accent.withValues(alpha: 0.08),
              blurRadius: 8)],
        ),
        child: TextField(
          controller: ctrl,
          obscureText: !visible,
          autofocus: true,
          enabled: !isChecking,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => isChecking ? null : onSubmit(),
          style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.w700,
              letterSpacing: 2.0, color: AppTheme.textPrimary),
          decoration: InputDecoration(
            hintText: '••••••••',
            hintStyle: const TextStyle(
                color: AppTheme.textMuted, letterSpacing: 2,
                fontWeight: FontWeight.w400),
            border: InputBorder.none,
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 14, right: 8),
              child: Icon(Icons.vpn_key_rounded,
                  size: 16, color: accent.withValues(alpha: 0.7)),
            ),
            prefixIconConstraints:
            const BoxConstraints(minWidth: 0, minHeight: 0),
            suffixIcon: GestureDetector(
              onTap: isChecking ? null : onToggleVisible,
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Icon(
                    visible
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    size: 18, color: AppTheme.textHint),
              ),
            ),
            suffixIconConstraints:
            const BoxConstraints(minWidth: 0, minHeight: 0),
          ),
        ),
      ),
    ]);
  }
}

// ══════════════════════════════════════════════════════════════
// ENTER BUTTON — CTA utama
// ══════════════════════════════════════════════════════════════
class _EnterButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color accent, dark;
  final bool isLoading;
  final VoidCallback? onTap;

  const _EnterButton({
    required this.label,
    required this.icon,
    required this.accent,
    required this.dark,
    required this.isLoading,
    required this.onTap,
  });

  @override
  State<_EnterButton> createState() => _EnterButtonState();
}

class _EnterButtonState extends State<_EnterButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press;
  late final Animation<double>   _scale;

  @override
  void initState() {
    super.initState();
    _press = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 90));
    _scale = Tween<double>(begin: 1.0, end: 0.96)
        .animate(CurvedAnimation(parent: _press, curve: Curves.easeOut));
  }

  @override
  void dispose() { _press.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null && !widget.isLoading;
    return GestureDetector(
      onTapDown: enabled ? (_) => _press.forward() : null,
      onTapUp: enabled ? (_) { _press.reverse(); widget.onTap?.call(); } : null,
      onTapCancel: enabled ? () => _press.reverse() : null,
      child: ScaleTransition(
        scale: _scale,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: double.infinity,
          height: 52,
          decoration: BoxDecoration(
            gradient: enabled
                ? LinearGradient(
              colors: [_lighten(widget.accent, 0.05), widget.dark],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            )
                : null,
            color: enabled ? null : AppTheme.border,
            borderRadius: BorderRadius.circular(16),
            boxShadow: enabled
                ? [
              BoxShadow(color: widget.dark.withValues(alpha: 0.45),
                  blurRadius: 0, offset: const Offset(0, 4)),
              BoxShadow(color: widget.accent.withValues(alpha: 0.22),
                  blurRadius: 12, offset: const Offset(0, 6)),
            ]
                : null,
          ),
          child: Stack(children: [
            if (enabled)
              Positioned(top: 0, left: 0, right: 0,
                child: Container(
                  height: 20,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      Colors.white.withValues(alpha: 0.22),
                      Colors.white.withValues(alpha: 0.0),
                    ], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                    borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                ),
              ),
            Center(
              child: widget.isLoading
                  ? const SizedBox(width: 22, height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: Colors.white))
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(widget.icon, size: 19,
                    color: enabled ? Colors.white : AppTheme.textHint),
                const SizedBox(width: 8),
                Text(widget.label,
                    style: TextStyle(
                        fontSize: 14.5, fontWeight: FontWeight.w800,
                        color: enabled ? Colors.white : AppTheme.textHint,
                        letterSpacing: -0.1)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// DELETE BUTTON
// ══════════════════════════════════════════════════════════════
class _DeleteButton extends StatelessWidget {
  final VoidCallback onDelete;
  const _DeleteButton({required this.onDelete});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onDelete,
    child: Container(
      width: double.infinity,
      height: 44,
      decoration: BoxDecoration(
        color: AppTheme.error.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: AppTheme.error.withValues(alpha: 0.22), width: 1.5),
      ),
      child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.delete_outline_rounded, size: 16, color: AppTheme.error),
        SizedBox(width: 6),
        Text('Hapus Ruangan',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                color: AppTheme.error)),
      ]),
    ),
  );
}