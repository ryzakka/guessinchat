// lib/screens/tournament/tournament_screen_builders.dart
//
// Semua widget private yang dipakai TournamentScreen:
//
//   WAITING ROOM
//     _WaitingHeader     — header animasi ruang tunggu
//     _InfoCard          — info kategori/kesulitan/total + edit tap
//     _PlayersCard       — daftar pemain + status siap
//     _ActionBar         — tombol Siap & Mulai Turnamen
//     _PillBtn           — tombol pill dengan spring animation
//     _Chip              — tag kecil (Siap / Menunggu)
//     _WaitingBubble     — bubble chat di waiting room
//     _FireBg / _FBP / _FP — latar api partikel
//
//   ACTIVE ARENA
//     _ProgressBanner    — banner progres soal + progress bar
//     _ActiveBubble      — bubble chat arena aktif
//     _InputBar          — input chat arena (waiting + active)
//     _TimerChip         — chip timer soal
//     _BotBanner         — banner "AI menyiapkan soal..."
//     _Btn               — tombol icon app bar
//     _Label             — label section sheet edit info

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:guessinchat/app_theme.dart';
import 'package:flutter/services.dart';

import '../../models/chat_message.dart';
import 'package:guessinchat/widgets/game_art.dart';

// ── Tema warna ────────────────────────────────────────────────
const _kRed     = Color(0xFFDC2626);
const _kRedDk   = Color(0xFF7F1D1D);
const _kYellow  = Color(0xFFFBBF24);
const _kYellDk  = AppTheme.warning;
const _kGreen   = AppTheme.success;
const _kGreenDk = Color(0xFF065F46);

Color _darken(Color c, [double a = 0.15]) {
  final h = HSLColor.fromColor(c);
  return h.withLightness((h.lightness - a).clamp(0.0, 1.0)).toColor();
}

// ══════════════════════════════════════════════════════════════
// WAITING ROOM — HEADER
// ══════════════════════════════════════════════════════════════

class WaitingHeader extends StatefulWidget {
  const WaitingHeader({super.key});
  @override State<WaitingHeader> createState() => _WaitingHeaderState();
}
class _WaitingHeaderState extends State<WaitingHeader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  @override void initState() {
    super.initState();
    _c = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 2400))..repeat(reverse: true);
  }
  @override void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, __) => Column(children: [
      Transform.translate(
        offset: Offset(0, -5 + _c.value * 5),
        child: Container(width: 68, height: 68,
            decoration: const BoxDecoration(
                gradient: RadialGradient(colors: [_kYellow, _kYellDk]),
                shape: BoxShape.circle),
            child: const Center(
                child: EmojiText('🏆', style: TextStyle(fontSize: 32)))),
      ),
      const SizedBox(height: 8),
      const Text('ARENA TURNAMEN',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900,
              color: Colors.white, letterSpacing: 1.5)),
      const SizedBox(height: 3),
      Text('Tandai siap untuk memulai',
          style: TextStyle(fontSize: 11.5,
              color: Colors.white.withValues(alpha: 0.45))),
    ]),
  );
}

// ══════════════════════════════════════════════════════════════
// WAITING ROOM — INFO CARD
// ══════════════════════════════════════════════════════════════

class InfoCard extends StatelessWidget {
  final String category, difficulty;
  final int    total;
  final bool   isHost;
  final VoidCallback? onTap;
  const InfoCard({super.key,
    required this.category, required this.difficulty,
    required this.total, required this.isHost, this.onTap});

  @override
  Widget build(BuildContext context) {
    final (String em, Color col) = switch (difficulty) {
      'sulit'  => ('🔥', _kRed),
      'sedang' => ('⚡', _kYellow),
      _        => ('⭐', _kGreen),
    };
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
            color: AppTheme.surface.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kYellow.withValues(alpha: 0.25))),
        child: Row(children: [
          EmojiText(category.isNotEmpty ? category.split(' ').first : '❓',
              style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 9),
          Expanded(child: Text(
              category.isNotEmpty
                  ? category.split(' ').skip(1).join(' ')
                  : 'Belum ditentukan',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                  color: Colors.white.withValues(alpha: 0.85)),
              overflow: TextOverflow.ellipsis)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
                color: col.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: col.withValues(alpha: 0.40))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(em, style: const TextStyle(fontSize: 11)),
              const SizedBox(width: 4),
              Text(difficulty[0].toUpperCase() + difficulty.substring(1),
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800,
                      color: col)),
            ]),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
                color: AppTheme.surface.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(8)),
            child: Text('${total}x', style: const TextStyle(
                fontSize: 10, fontWeight: FontWeight.w800,
                color: Colors.white70)),
          ),
          if (isHost && onTap != null) ...[
            const SizedBox(width: 6),
            AppIcon(Icons.edit_rounded, size: 13,
                color: Colors.white.withValues(alpha: 0.35)),
          ],
        ]),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// WAITING ROOM — PLAYERS CARD
// ══════════════════════════════════════════════════════════════

class PlayersCard extends StatelessWidget {
  final List<Map<String, dynamic>> players;
  final String myName;
  final int readyCount, totalCount;
  final Color Function(String) avatarColor;
  final String Function(String) initials;
  const PlayersCard({super.key,
    required this.players, required this.myName,
    required this.readyCount, required this.totalCount,
    required this.avatarColor, required this.initials});

  @override
  Widget build(BuildContext context) {
    final allReady = totalCount >= 2 && readyCount == totalCount;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: AppTheme.surface.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const EmojiText('👥', style: TextStyle(fontSize: 14)),
          const SizedBox(width: 6),
          const Text('Peserta', style: TextStyle(fontSize: 12,
              fontWeight: FontWeight.w800, color: Colors.white)),
          const Spacer(),
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
                color: allReady
                    ? _kGreen.withValues(alpha: 0.18)
                    : Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: allReady
                        ? _kGreen.withValues(alpha: 0.50)
                        : Colors.white24)),
            child: Text('$readyCount/$totalCount Siap',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800,
                    color: allReady ? _kGreen : Colors.white.withValues(alpha: 0.55))),
          ),
        ]),
        const SizedBox(height: 10),
        if (players.isEmpty)
          Center(child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text('Belum ada pemain aktif',
                  style: TextStyle(fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.30)))))
        else ...players.map((p) {
          final name  = p['player_name'] as String? ?? '?';
          final ready = p['is_ready'] == true;
          final isMe  = name == myName;
          final col   = avatarColor(name);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              decoration: BoxDecoration(
                  color: ready
                      ? _kGreen.withValues(alpha: 0.10)
                      : Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: ready
                          ? _kGreen.withValues(alpha: 0.30)
                          : Colors.white.withValues(alpha: 0.07))),
              child: Row(children: [
                Container(width: 32, height: 32,
                  decoration: BoxDecoration(
                      gradient: LinearGradient(
                          colors: [col, _darken(col)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight),
                      shape: BoxShape.circle),
                  child: Center(child: Text(initials(name),
                      style: const TextStyle(fontSize: 11,
                          fontWeight: FontWeight.w900, color: Colors.white))),
                ),
                const SizedBox(width: 9),
                Expanded(child: Row(children: [
                  Flexible(child: Text(name,
                      style: TextStyle(fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.88)),
                      overflow: TextOverflow.ellipsis)),
                  if (isMe) ...[
                    const SizedBox(width: 5),
                    Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                            color: _kYellow.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(5)),
                        child: const Text('Kamu', style: TextStyle(
                            fontSize: 8, fontWeight: FontWeight.w800,
                            color: _kYellow))),
                  ],
                ])),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: ready
                      ? WaitingChip(label: '✅ Siap', color: _kGreen,
                      key: const ValueKey('r'))
                      : WaitingChip(label: 'Menunggu', color: Colors.white38,
                      key: const ValueKey('w')),
                ),
              ]),
            ),
          );
        }),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// WAITING ROOM — ACTION BAR
// ══════════════════════════════════════════════════════════════

class ActionBar extends StatelessWidget {
  final bool isHost, isReady, canStart;
  final int readyCount, totalCount;
  final VoidCallback onReady;
  final VoidCallback? onStart;
  const ActionBar({super.key,
    required this.isHost, required this.isReady,
    required this.canStart, required this.readyCount,
    required this.totalCount, required this.onReady, this.onStart});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(14, 10, 14,
          MediaQuery.of(context).padding.bottom + 10),
      decoration: BoxDecoration(color: const Color(0xFF0D0A16),
          border: Border(top: BorderSide(
              color: Colors.white.withValues(alpha: 0.07)))),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (isHost && !canStart)
          Padding(padding: const EdgeInsets.only(bottom: 8),
              child: EmojiText(
                  totalCount < 2
                      ? '⚠️ Butuh minimal 2 pemain untuk mulai'
                      : '⏳ Menunggu semua siap ($readyCount/$totalCount)',
                  style: TextStyle(fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.40)),
                  textAlign: TextAlign.center)),
        Row(children: [
          Expanded(child: PillBtn(
              label: isReady ? '✅ Siap!' : '👋 Tandai Siap',
              colors: isReady
                  ? [_kGreenDk, _kGreen] : [_kYellDk, _kYellow],
              onTap: onReady)),
          if (isHost) ...[
            const SizedBox(width: 10),
            Expanded(child: PillBtn(
                label: canStart ? '🚀 Mulai Turnamen!' : '🔒 Belum Bisa',
                colors: canStart
                    ? [_kRedDk, _kRed]
                    : [const Color(0xFF1C1C1C), const Color(0xFF252525)],
                textColor: canStart
                    ? Colors.white : Colors.white.withValues(alpha: 0.25),
                onTap: canStart ? onStart : null)),
          ],
        ]),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// WAITING ROOM — PILL BUTTON
// ══════════════════════════════════════════════════════════════

class PillBtn extends StatefulWidget {
  final String label;
  final List<Color> colors;
  final Color? textColor;
  final VoidCallback? onTap;
  const PillBtn({super.key,
    required this.label, required this.colors,
    this.textColor, this.onTap});
  @override State<PillBtn> createState() => _PillBtnState();
}
class _PillBtnState extends State<PillBtn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _s;
  @override void initState() {
    super.initState();
    _c = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 70));
    _s = Tween<double>(begin: 1.0, end: 0.95)
        .animate(CurvedAnimation(parent: _c, curve: Curves.easeOut));
  }
  @override void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final en = widget.onTap != null;
    final isDisabled = widget.colors.first == const Color(0xFF1C1C1C);
    return GestureDetector(
      onTapDown: en ? (_) => _c.forward() : null,
      onTapUp:   en ? (_) { _c.reverse(); widget.onTap?.call(); } : null,
      onTapCancel: () => _c.reverse(),
      child: AnimatedBuilder(animation: _s,
        builder: (_, child) =>
            Transform.scale(scale: _s.value, child: child),
        child: Container(height: 52,
          decoration: BoxDecoration(
              gradient: !isDisabled && en
                  ? LinearGradient(colors: widget.colors) : null,
              color: isDisabled ? widget.colors.first : null,
              borderRadius: BorderRadius.circular(15),
              boxShadow: !isDisabled && en
                  ? [BoxShadow(
                  color: widget.colors.first.withValues(alpha: 0.50),
                  blurRadius: 0, offset: const Offset(0, 3.5))]
                  : null),
          child: Center(child: EmojiText(widget.label,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800,
                  color: widget.textColor ?? Colors.white))),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// CHIP (Siap / Menunggu)
// ══════════════════════════════════════════════════════════════

class WaitingChip extends StatelessWidget {
  final String label; final Color color;
  const WaitingChip({super.key, required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35))),
    child: EmojiText(label, style: TextStyle(fontSize: 10,
        fontWeight: FontWeight.w700, color: color)),
  );
}

// ══════════════════════════════════════════════════════════════
// WAITING ROOM — CHAT BUBBLE
// ══════════════════════════════════════════════════════════════

class WaitingBubble extends StatelessWidget {
  final ChatMessage msg;
  final bool isMe;
  final Color avatarColor;
  final String initials;
  const WaitingBubble({super.key,
    required this.msg, required this.isMe,
    required this.avatarColor, required this.initials});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
        left: isMe ? 40 : 0, right: isMe ? 0 : 40, bottom: 5),
    child: Row(
      mainAxisAlignment:
      isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (!isMe) ...[
          Container(width: 26, height: 26,
            decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: [avatarColor, _darken(avatarColor)]),
                shape: BoxShape.circle),
            child: Center(child: Text(initials,
                style: const TextStyle(fontSize: 9,
                    fontWeight: FontWeight.w900, color: Colors.white))),
          ),
          const SizedBox(width: 7),
        ],
        Flexible(child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
              color: isMe
                  ? _kYellow.withValues(alpha: 0.14)
                  : Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isMe ? 16 : 4),
                  bottomRight: Radius.circular(isMe ? 4 : 16)),
              border: Border.all(
                  color: isMe
                      ? _kYellow.withValues(alpha: 0.23)
                      : Colors.white.withValues(alpha: 0.07))),
          child: Column(
              crossAxisAlignment: isMe
                  ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (!isMe) ...[
                  Text(msg.sender, style: TextStyle(fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: _kYellow.withValues(alpha: 0.75))),
                  const SizedBox(height: 2),
                ],
                Text(msg.text, style: TextStyle(fontSize: 13, height: 1.35,
                    color: Colors.white.withValues(alpha: 0.88))),
              ]),
        )),
      ],
    ),
  );
}

// ══════════════════════════════════════════════════════════════
// ACTIVE ARENA — PROGRESS BANNER
// ══════════════════════════════════════════════════════════════

class ProgressBanner extends StatelessWidget {
  final int current, total; final bool quizOpen;
  const ProgressBanner({super.key,
    required this.current, required this.total, required this.quizOpen});

  @override
  Widget build(BuildContext context) {
    final done = (current - (quizOpen ? 1 : 0)).clamp(0, total);
    final frac = total > 0 ? (done / total).clamp(0.0, 1.0) : 0.0;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 11),
      decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            _kYellDk.withValues(alpha: 0.14), _kYellow.withValues(alpha: 0.06)]),
          border: Border(bottom: BorderSide(
              color: _kYellow.withValues(alpha: 0.20)))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_kYellDk, _kYellow]),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [BoxShadow(color: _kYellDk.withValues(alpha: 0.5),
                      blurRadius: 0, offset: const Offset(0, 2))]),
              child: const EmojiText('🏆 TURNAMEN',
                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900,
                      color: Colors.white, letterSpacing: 0.8))),
          const SizedBox(width: 10),
          Text('Soal $done / $total', style: const TextStyle(
              fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white)),
          const Spacer(),
          Text('${(frac * 100).toInt()}%', style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.w900,
              color: _kYellow.withValues(alpha: 0.9))),
        ]),
        const SizedBox(height: 7),
        Stack(children: [
          Container(height: 5, decoration: BoxDecoration(
              color: AppTheme.surface.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(3))),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: frac),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => FractionallySizedBox(
              widthFactor: v,
              child: Container(height: 5, decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_kYellDk, _kYellow]),
                  borderRadius: BorderRadius.circular(3),
                  boxShadow: [BoxShadow(
                      color: _kYellow.withValues(alpha: 0.45), blurRadius: 5)])),
            ),
          ),
        ]),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// ACTIVE ARENA — CHAT BUBBLE
// ══════════════════════════════════════════════════════════════

class ActiveBubble extends StatelessWidget {
  final ChatMessage msg;
  final bool isMe, isGrouped, isLastInGroup;
  final Color avatarColor;
  final String initials;
  final VoidCallback? onAvatarTap;
  const ActiveBubble({super.key,
    required this.msg, required this.isMe,
    required this.avatarColor, required this.initials,
    required this.isGrouped, required this.isLastInGroup,
    this.onAvatarTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          left: isMe ? 48 : 0, right: isMe ? 0 : 48, bottom: 4),
      child: Row(
        mainAxisAlignment:
        isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe && !isGrouped) ...[
            GestureDetector(onTap: onAvatarTap,
                child: Container(width: 30, height: 30,
                  decoration: BoxDecoration(
                      gradient: LinearGradient(
                          colors: [avatarColor, _darken(avatarColor)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight),
                      shape: BoxShape.circle),
                  child: Center(child: Text(initials,
                      style: const TextStyle(fontSize: 11,
                          fontWeight: FontWeight.w900, color: Colors.white))),
                )),
            const SizedBox(width: 7),
          ] else if (!isMe) const SizedBox(width: 37),
          Flexible(child: Column(
            crossAxisAlignment: isMe
                ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (!isMe && !isGrouped) Padding(
                padding: const EdgeInsets.only(bottom: 3, left: 3),
                child: Text(msg.sender, style: TextStyle(fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: avatarColor.withValues(alpha: 0.90))),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 13, vertical: 9),
                decoration: BoxDecoration(
                    color: isMe
                        ? _kYellow.withValues(alpha: 0.17)
                        : Colors.white.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(18),
                        topRight: const Radius.circular(18),
                        bottomLeft: Radius.circular(
                            isMe ? 18 : (isLastInGroup ? 5 : 18)),
                        bottomRight: Radius.circular(
                            isMe ? (isLastInGroup ? 5 : 18) : 18)),
                    border: Border.all(
                        color: isMe
                            ? _kYellow.withValues(alpha: 0.26)
                            : Colors.white.withValues(alpha: 0.09))),
                child: Text(msg.text, style: TextStyle(fontSize: 13.5,
                    height: 1.35,
                    color: Colors.white.withValues(alpha: 0.92))),
              ),
            ],
          )),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// INPUT BAR  (dipakai di waiting & active)
// ══════════════════════════════════════════════════════════════

class TournamentInputBar extends StatefulWidget {
  final TextEditingController controller;
  final bool quizOpen;
  final VoidCallback onSend;
  const TournamentInputBar({super.key,
    required this.controller, required this.quizOpen,
    required this.onSend});
  @override State<TournamentInputBar> createState() => _TournamentInputBarState();
}
class _TournamentInputBarState extends State<TournamentInputBar> {
  late final FocusNode _f;
  bool _hasText = false, _focused = false;
  @override void initState() {
    super.initState();
    _f = FocusNode()
      ..addListener(() => setState(() => _focused = _f.hasFocus));
    _hasText = widget.controller.text.trim().isNotEmpty;
    widget.controller.addListener(_onTextChanged);
  }
  void _onTextChanged() {
    if (mounted) setState(() => _hasText = widget.controller.text.trim().isNotEmpty);
  }

  @override void dispose() { widget.controller.removeListener(_onTextChanged); _f.dispose(); super.dispose(); }
  void _send() {
    if (!_hasText || widget.quizOpen) return;
    HapticFeedback.lightImpact();
    widget.onSend();
  }
  @override
  Widget build(BuildContext context) {
    final canSend = _hasText && !widget.quizOpen;
    return Container(
      decoration: BoxDecoration(
          color: const Color(0xFF12091E),
          border: Border(top: BorderSide(
              color: _focused
                  ? _kYellow.withValues(alpha: 0.28)
                  : Colors.white.withValues(alpha: 0.07)))),
      child: SafeArea(top: false, child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(maxHeight: 100),
            decoration: BoxDecoration(
                color: AppTheme.surface.withValues(alpha: _focused ? 0.09 : 0.06),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                    color: _focused
                        ? _kYellow.withValues(alpha: 0.42)
                        : Colors.white.withValues(alpha: 0.10),
                    width: _focused ? 1.8 : 1.2)),
            child: TextField(
                controller: widget.controller, focusNode: _f,
                textCapitalization: TextCapitalization.sentences,
                maxLines: null, enabled: !widget.quizOpen,
                style: const TextStyle(fontSize: 13.5,
                    color: Colors.white, height: 1.4),
                decoration: InputDecoration(
                    hintText: widget.quizOpen
                        ? '⏳ Kuis berlangsung...' : '💬 Tulis pesan...',
                    hintStyle: TextStyle(
                        color: Colors.white.withValues(alpha: 0.30),
                        fontSize: 13.5),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10)),
                onSubmitted: (_) => _send()),
          )),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: canSend ? _send : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 44, height: 44,
              decoration: BoxDecoration(
                  gradient: canSend
                      ? const LinearGradient(colors: [_kYellDk, _kYellow])
                      : null,
                  color: canSend ? null : Colors.white.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: canSend
                      ? [BoxShadow(color: _kYellDk.withValues(alpha: 0.55),
                      blurRadius: 0, offset: const Offset(0, 3))]
                      : null),
              child: AppIcon(
                  canSend ? Icons.send_rounded : Icons.send_outlined,
                  color: canSend
                      ? Colors.white : Colors.white.withValues(alpha: 0.22),
                  size: 19),
            ),
          ),
        ]),
      )),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// SHARED SMALL WIDGETS
// ══════════════════════════════════════════════════════════════

/// Tombol icon di app bar turnamen
class TournamentBtn extends StatelessWidget {
  final IconData? icon; final String? emoji;
  final Color? iconColor, accent;
  final VoidCallback onTap;
  const TournamentBtn({super.key, this.icon, this.emoji,
    this.iconColor, this.accent, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final ac = accent ?? Colors.white.withValues(alpha: 0.10);
    return GestureDetector(onTap: onTap,
      child: Container(width: 38, height: 38,
        decoration: BoxDecoration(
            color: ac.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: ac.withValues(alpha: 0.25))),
        child: Center(child: emoji != null
            ? EmojiText(emoji!, style: const TextStyle(fontSize: 18))
            : AppIcon(icon, size: 18,
            color: iconColor ?? Colors.white.withValues(alpha: 0.75))),
      ),
    );
  }
}

/// Chip timer soal
class TimerChip extends StatelessWidget {
  final int seconds; final String diffKey;
  const TimerChip({super.key, required this.seconds, required this.diffKey});
  @override
  Widget build(BuildContext context) {
    final urgent = switch (diffKey) {
      'sulit'  => seconds <= 15,
      'sedang' => seconds <= 10,
      _        => seconds <= 7,
    };
    final col = urgent ? _kRed : _kYellow;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
          color: col.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: col.withValues(alpha: 0.45))),
      child: EmojiText('⏱ $seconds', style: TextStyle(fontSize: 13,
          fontWeight: FontWeight.w900, color: col)),
    );
  }
}

/// Banner "AI sedang menyiapkan soal"
class BotBanner extends StatelessWidget {
  const BotBanner({super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          _kYellDk.withValues(alpha: 0.15), _kYellow.withValues(alpha: 0.06)]),
        border: Border(bottom: BorderSide(
            color: _kYellow.withValues(alpha: 0.20)))),
    child: Row(children: [
      Container(width: 34, height: 34,
          decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_kYellDk, _kYellow]),
              borderRadius: BorderRadius.circular(10)),
          child: const Center(child: UiIcon(UiIcons.bintangAi, size: 24))),
      const SizedBox(width: 11),
      const Expanded(child: Align(
          alignment: Alignment.centerLeft,
          child: TextBanner(TextBanners.aiBerpikir, width: 110,
              label: 'AI sedang menyiapkan soal...'))),
      const UiIcon(UiIcons.bintangAi, size: 26),
    ]),
  );
}

// ══════════════════════════════════════════════════════════════
// FIRE BACKGROUND (waiting room)
// ══════════════════════════════════════════════════════════════

class FireBg extends StatefulWidget {
  const FireBg({super.key});
  @override State<FireBg> createState() => _FireBgState();
}
class _FireBgState extends State<FireBg>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  @override void initState() {
    super.initState();
    _c = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 2000))..repeat(reverse: true);
  }
  @override void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, __) => CustomPaint(
        painter: _FBP(_c.value), child: const SizedBox.expand()),
  );
}
class _FBP extends CustomPainter {
  final double t;
  static final _rng = math.Random(42);
  static final _pts = List.generate(24, (i) => _FP(_rng, i));
  const _FBP(this.t);
  @override void paint(Canvas canvas, Size size) {
    for (final p in _pts) {
      final py = (p.sy - t * p.sp + 1.0) % 1.0;
      final px = p.x + math.sin(t * p.wb * math.pi * 2 + p.ph) * 0.025;
      final alpha = py > 0.8 ? ((1 - py) / 0.2) * p.ma
          : py < 0.15 ? (py / 0.15) * p.ma : p.ma;
      canvas.drawCircle(Offset(px * size.width, py * size.height), p.r,
          Paint()
            ..color = p.c.withValues(alpha: alpha.clamp(0.0, 1.0))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    }
  }
  @override bool shouldRepaint(_FBP o) => o.t != t;
}
class _FP {
  final double x, sy, sp, wb, ph, r, ma; final Color c;
  _FP(math.Random rng, int i)
      : x  = rng.nextDouble(), sy = rng.nextDouble(),
        sp = 0.06 + rng.nextDouble() * 0.10,
        wb = 0.5  + rng.nextDouble() * 2.0,
        ph = rng.nextDouble() * math.pi * 2,
        r  = 2.0  + rng.nextDouble() * 5.0,
        ma = 0.03 + rng.nextDouble() * 0.07,
        c  = i % 3 == 0 ? const Color(0xFFFBBF24)
            : i % 3 == 1 ? const Color(0xFFDC2626)
            : const Color(0xFFF97316);
}
