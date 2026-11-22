// lib/screens/tournament/tournament_chat_widgets.dart
//
// Widget chat khusus ruang TURNAMEN.
// Hanya berisi QuizResultBubble dan helper minimalnya.
// Tidak bergantung ke basic_chat_widgets.

import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:guessinchat/models/chat_message.dart';
import 'package:guessinchat/app_theme.dart';
import 'package:guessinchat/screens/profile/edit_profile_screen.dart' show kFrames, ProfileFramedAvatar;
import '../shared/quiz_constants.dart';
import 'package:guessinchat/widgets/game_art.dart';

// ─────────────────────────────────────────────────────────────
// HELPERS
// ─────────────────────────────────────────────────────────────
Color _darken(Color c, [double amt = 0.18]) =>
    HSLColor.fromColor(c)
        .withLightness((HSLColor.fromColor(c).lightness - amt).clamp(0.0, 1.0))
        .toColor();

Color _lighten(Color c, [double amt = 0.12]) =>
    HSLColor.fromColor(c)
        .withLightness((HSLColor.fromColor(c).lightness + amt).clamp(0.0, 1.0))
        .toColor();

// ─────────────────────────────────────────────────────────────
// MESSAGE BUBBLE — dipakai di chat arena turnamen
// ─────────────────────────────────────────────────────────────
class MessageBubble extends StatefulWidget {
  final ChatMessage msg;
  final bool isMe;
  final Color avatarColor;
  final String initials;
  final String avatarFrame;
  final VoidCallback? onAvatarTap;
  final bool isGrouped;
  final bool isLastInGroup;

  const MessageBubble({
    super.key,
    required this.msg,
    required this.isMe,
    required this.avatarColor,
    required this.initials,
    this.avatarFrame = 'none',
    this.onAvatarTap,
    this.isGrouped = false,
    this.isLastInGroup = true,
  });

  @override
  State<MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MessageBubble>
    with TickerProviderStateMixin {
  late final AnimationController _press;
  late final Animation<double> _scale;
  late final AnimationController _enterCtrl;
  late final Animation<double> _enterScale;
  late final Animation<double> _enterOpacity;

  @override
  void initState() {
    super.initState();
    _press = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 80));
    _scale = Tween<double>(begin: 1.0, end: 0.97)
        .animate(CurvedAnimation(parent: _press, curve: Curves.easeOut));
    _enterCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    _enterScale = Tween<double>(begin: 0.85, end: 1.0)
        .animate(CurvedAnimation(parent: _enterCtrl, curve: Curves.easeOutBack));
    _enterOpacity = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _enterCtrl, curve: Curves.easeOut));
    _enterCtrl.forward();
  }

  @override
  void dispose() {
    _press.dispose();
    _enterCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.msg.isBot) {
      return FadeTransition(
        opacity: _enterOpacity,
        child: ScaleTransition(
          scale: _enterScale,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceSubtle,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Text(widget.msg.text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w500)),
              ),
            ),
          ),
        ),
      );
    }

    final time =
        '${widget.msg.createdAt.hour.toString().padLeft(2, '0')}:${widget.msg.createdAt.minute.toString().padLeft(2, '0')}';
    final showAvatar = !widget.isMe && widget.isLastInGroup;
    final showName = !widget.isMe && !widget.isGrouped;
    final bottomGap = widget.isLastInGroup ? 8.0 : 2.0;

    final double tl = widget.isGrouped && !widget.isMe ? 6 : 20;
    final double tr = widget.isGrouped && widget.isMe ? 6 : 20;
    final double bl = widget.isLastInGroup && !widget.isMe ? 6 : 20;
    final double br = widget.isLastInGroup && widget.isMe ? 6 : 20;

    final myDecoration = BoxDecoration(
      gradient: const LinearGradient(
          colors: [AppTheme.primaryLight, AppTheme.primaryDark],
          begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.only(
          topLeft: Radius.circular(tl), topRight: Radius.circular(tr),
          bottomLeft: Radius.circular(bl), bottomRight: Radius.circular(br)),
      boxShadow: [
        BoxShadow(color: AppTheme.primaryDark.withValues(alpha: 0.42),
            blurRadius: 0, offset: const Offset(0, 2.5)),
        BoxShadow(color: AppTheme.primary.withValues(alpha: 0.18),
            blurRadius: 8, offset: const Offset(0, 3)),
      ],
    );

    final theirDecoration = BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.only(
          topLeft: Radius.circular(tl), topRight: Radius.circular(tr),
          bottomLeft: Radius.circular(bl), bottomRight: Radius.circular(br)),
      border: Border.all(color: widget.avatarColor.withValues(alpha: 0.2), width: 1.5),
      boxShadow: [
        BoxShadow(color: widget.avatarColor.withValues(alpha: 0.12),
            blurRadius: 0, offset: const Offset(0, 2)),
        BoxShadow(color: AppTheme.shadow.withValues(alpha: 0.04),
            blurRadius: 6, offset: const Offset(0, 2)),
      ],
    );

    return FadeTransition(
      opacity: _enterOpacity,
      child: ScaleTransition(
        scale: _enterScale,
        alignment: widget.isMe ? Alignment.bottomRight : Alignment.bottomLeft,
        child: Padding(
          padding: EdgeInsets.only(
              bottom: bottomGap,
              left: widget.isMe ? 52 : 0,
              right: widget.isMe ? 0 : 52),
          child: Row(
            mainAxisAlignment:
            widget.isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!widget.isMe)
                showAvatar
                    ? GestureDetector(
                  onTap: widget.onAvatarTap,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 7, bottom: 1),
                    child: ProfileFramedAvatar(
                      emoji: widget.initials,
                      color: widget.avatarColor,
                      frame: kFrames.firstWhere(
                              (f) => f.id == widget.avatarFrame,
                          orElse: () => kFrames[0]),
                      size: 34,
                    ),
                  ),
                )
                    : const SizedBox(width: 41),
              Flexible(
                child: GestureDetector(
                  onTapDown: (_) => _press.forward(),
                  onTapUp: (_) => _press.reverse(),
                  onTapCancel: () => _press.reverse(),
                  child: ScaleTransition(
                    scale: _scale,
                    child: Column(
                      crossAxisAlignment: widget.isMe
                          ? CrossAxisAlignment.end
                          : CrossAxisAlignment.start,
                      children: [
                        if (showName)
                          Padding(
                            padding: const EdgeInsets.only(left: 4, bottom: 3),
                            child: Text(widget.msg.sender,
                                style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: widget.avatarColor,
                                    letterSpacing: 0.1)),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                          decoration: widget.isMe ? myDecoration : theirDecoration,
                          child: Stack(children: [
                            if (widget.isMe)
                              Positioned(
                                top: -9, left: -14, right: -14,
                                child: Container(
                                  height: 14,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(colors: [
                                      Colors.white.withValues(alpha: 0.24),
                                      Colors.white.withValues(alpha: 0.0),
                                    ], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                                  ),
                                ),
                              ),
                            Text(widget.msg.text,
                                style: TextStyle(
                                    color: widget.isMe ? Colors.white : AppTheme.textPrimary,
                                    fontSize: 13.5,
                                    height: 1.42)),
                          ]),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 3, left: 2, right: 2),
                          child: Text(time,
                              style: TextStyle(
                                  fontSize: 9.5,
                                  color: widget.isMe
                                      ? AppTheme.primaryDark.withValues(alpha: 0.55)
                                      : AppTheme.textHint,
                                  fontWeight: FontWeight.w500)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// CHAT INPUT BAR — untuk arena turnamen
// ─────────────────────────────────────────────────────────────
class ChatInputBar extends StatefulWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback? onQuizTap;
  final bool isBotProcessing;
  final bool quizOpen;
  final bool showQuizButton;
  final Color? accentColor;

  const ChatInputBar({
    super.key,
    required this.controller,
    required this.onSend,
    this.onQuizTap,
    this.isBotProcessing = false,
    this.quizOpen = false,
    this.showQuizButton = false,
    this.accentColor,
  });

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar>
    with SingleTickerProviderStateMixin {
  late final FocusNode _focus;
  late final AnimationController _sendAnim;
  late final Animation<double> _sendScale;
  bool _focused = false;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _focus = FocusNode()
      ..addListener(() => setState(() => _focused = _focus.hasFocus));
    _sendAnim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 100));
    _sendScale = Tween<double>(begin: 1.0, end: 0.88)
        .animate(CurvedAnimation(parent: _sendAnim, curve: Curves.easeOut));
    widget.controller.addListener(
            () => setState(() => _hasText = widget.controller.text.trim().isNotEmpty));
  }

  @override
  void dispose() {
    _focus.dispose();
    _sendAnim.dispose();
    super.dispose();
  }

  void _send() {
    if (!_hasText) return;
    HapticFeedback.mediumImpact();
    _sendAnim.forward().then((_) => _sendAnim.reverse());
    widget.onSend();
  }

  @override
  Widget build(BuildContext context) {
    final ac = widget.accentColor ?? AppTheme.primary;
    final acDark = _darken(ac);
    final disabled = widget.isBotProcessing || widget.quizOpen;
    final canSend = _hasText && !disabled;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border(
          top: BorderSide(
            color: _focused ? ac.withValues(alpha: 0.28) : AppTheme.border,
            width: _focused ? 1.5 : 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: _focused
                ? ac.withValues(alpha: 0.20)
                : AppTheme.shadow.withValues(alpha: 0.05),
            blurRadius: _focused ? 20 : 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                constraints: const BoxConstraints(maxHeight: 120),
                decoration: BoxDecoration(
                  color: _focused ? Colors.white : AppTheme.surfaceAlt,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _focused ? ac.withValues(alpha: 0.5) : AppTheme.border,
                    width: _focused ? 2.0 : 1.2,
                  ),
                  boxShadow: _focused
                      ? [BoxShadow(color: ac.withValues(alpha: 0.1), blurRadius: 14)]
                      : null,
                ),
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: null,
                  style: const TextStyle(
                      fontSize: 13.5, height: 1.4, color: AppTheme.textPrimary),
                  decoration: InputDecoration(
                    hintText: disabled
                        ? (widget.quizOpen ? '⏳ Kuis sedang berlangsung...' : 'Menunggu...')
                        : 'Tulis pesan...',
                    hintStyle: const TextStyle(color: AppTheme.textHint, fontSize: 13.5),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                  onSubmitted: (_) => _send(),
                  enabled: !disabled,
                ),
              ),
            ),
            const SizedBox(width: 8),
            ScaleTransition(
              scale: _sendScale,
              child: GestureDetector(
                onTapDown: canSend ? (_) => _sendAnim.forward() : null,
                onTapUp: canSend ? (_) { _sendAnim.reverse(); _send(); } : null,
                onTapCancel: canSend ? () => _sendAnim.reverse() : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: canSend
                        ? LinearGradient(colors: [_lighten(ac, 0.05), acDark],
                        begin: Alignment.topLeft, end: Alignment.bottomRight)
                        : null,
                    color: canSend ? null : const Color(0xFFF0F4F8),
                    borderRadius: BorderRadius.circular(16),
                    border: canSend
                        ? null
                        : Border.all(color: AppTheme.border, width: 1.5),
                    boxShadow: canSend
                        ? [
                      BoxShadow(color: acDark.withValues(alpha: 0.55),
                          blurRadius: 0, offset: const Offset(0, 3.5)),
                      BoxShadow(color: ac.withValues(alpha: 0.28),
                          blurRadius: 12, offset: const Offset(0, 5)),
                    ]
                        : null,
                  ),
                  child: Stack(children: [
                    if (canSend)
                      Positioned(
                        top: 0, left: 0, right: 0,
                        child: Container(
                          height: 20,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [
                              Colors.white.withValues(alpha: 0.28),
                              Colors.white.withValues(alpha: 0.0),
                            ], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                            borderRadius:
                            const BorderRadius.vertical(top: Radius.circular(16)),
                          ),
                        ),
                      ),
                    Center(
                      child: AppIcon(
                        canSend ? Icons.send_rounded : Icons.send_outlined,
                        color: canSend ? Colors.white : AppTheme.textHint,
                        size: 20,
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// QUIZ RESULT BUBBLE  — compact result card sent into chat
// ─────────────────────────────────────────────────────────────

class QuizResultBubble extends StatefulWidget {
  final String rawText;
  const QuizResultBubble({super.key, required this.rawText});

  static Map<String, dynamic>? tryParse(String text) {
    if (!text.startsWith('📊RESULT:')) return null;
    try {
      return jsonDecode(text.substring('📊RESULT:'.length)) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  @override
  State<QuizResultBubble> createState() => _QuizResultBubbleState();
}

class _QuizResultBubbleState extends State<QuizResultBubble>
    with SingleTickerProviderStateMixin {
  bool _expanded = false;
  late final AnimationController _ctrl;
  late final Animation<double> _expandAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 300));
    _expandAnim =
        CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _toggle() {
    HapticFeedback.selectionClick();
    setState(() => _expanded = !_expanded);
    _expanded ? _ctrl.forward() : _ctrl.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final data = QuizResultBubble.tryParse(widget.rawText);
    if (data == null) return const SizedBox.shrink();

    final question      = data['question']       as String? ?? '';
    final correctKey    = data['correct_key']    as String? ?? '';
    final correctText   = data['correct_text']   as String? ?? '';
    final category      = data['category']       as String? ?? '';
    final diffLabel     = data['difficulty']     as String? ?? '';
    final diffKey       = data['difficulty_key'] as String? ?? 'mudah';
    final correctPlayers = List<String>.from(data['correct_players'] as List? ?? []);
    final wrongPlayers   = List<String>.from(data['wrong_players']   as List? ?? []);
    final total          = correctPlayers.length + wrongPlayers.length;
    final accuracy       = total > 0 ? correctPlayers.length / total : 0.0;

    final (Color diffColor, String diffEmoji, Color diffDark) = switch (diffKey) {
      'sulit'  => (AppTheme.error,        '🔥', AppTheme.errorDark),
      'sedang' => (AppTheme.warningAmber, '⚡', AppTheme.warningBrown),
      _        => (AppTheme.success,      '⭐', AppTheme.successMid),
    };

    final Color accentColor = accuracy >= 0.7
        ? AppTheme.success
        : accuracy > 0 ? AppTheme.warningAmber
        : AppTheme.textHint;
    final Color accentDark = _darken(accentColor, 0.14);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      child: GestureDetector(
        onTap: _toggle,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _expanded
                  ? accentColor.withValues(alpha: 0.35)
                  : AppTheme.border,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: _expanded
                    ? accentColor.withValues(alpha: 0.10)
                    : Colors.black.withValues(alpha: 0.04),
                blurRadius: _expanded ? 14 : 6,
                offset: const Offset(0, 3),
              ),
              BoxShadow(
                color: accentDark.withValues(alpha: _expanded ? 0.28 : 0.16),
                blurRadius: 0,
                offset: const Offset(0, 2.5),
              ),
            ],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
              child: Row(children: [
                Container(
                  width: 4, height: 44,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [accentColor, accentDark],
                      begin: Alignment.topCenter, end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: accentColor.withValues(alpha: 0.22), width: 1.2),
                  ),
                  child: Center(
                    child: EmojiText(
                      total == 0 ? '💤'
                          : accuracy >= 0.7 ? '🏆'
                          : accuracy >= 0.4 ? '📊'
                          : '📉',
                      style: const TextStyle(fontSize: 17),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(spacing: 5, runSpacing: 4, children: [
                      if (category.isNotEmpty)
                        _MiniChip(label: category, color: AppTheme.primary),
                      _MiniChip(label: '$diffEmoji $diffLabel', color: diffColor),
                    ]),
                    const SizedBox(height: 5),
                    Row(children: [
                      if (correctPlayers.isNotEmpty) ...[
                        _ScorePill(count: correctPlayers.length, correct: true),
                        const SizedBox(width: 5),
                      ],
                      if (wrongPlayers.isNotEmpty)
                        _ScorePill(count: wrongPlayers.length, correct: false),
                      if (total == 0)
                        Text('Tidak ada jawaban',
                            style: TextStyle(fontSize: 10.5,
                                color: AppTheme.textHint.withValues(alpha: 0.7))),
                    ]),
                  ]),
                ),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  if (total > 0) _MiniArc(value: accuracy, color: accentColor),
                  const SizedBox(height: 4),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 260),
                    child: AppIcon(Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: _expanded ? accentColor : AppTheme.textMuted),
                  ),
                ]),
              ]),
            ),
            SizeTransition(
              sizeFactor: _expandAnim,
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Container(
                    height: 1,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        accentColor.withValues(alpha: 0.0),
                        accentColor.withValues(alpha: 0.25),
                        accentColor.withValues(alpha: 0.0),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (question.isNotEmpty) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceSubtle,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.border, width: 1.2),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.primary.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const EmojiText('❓ SOAL',
                                style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900,
                                    color: AppTheme.primaryDark, letterSpacing: 0.9)),
                          ),
                          const SizedBox(height: 6),
                          Text(question,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                                  color: AppTheme.textPrimary, height: 1.45)),
                        ]),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (correctText.isNotEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [AppTheme.successLight, Color(0xFFDCFCE7)]),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.success.withValues(alpha: 0.35), width: 1.2),
                          boxShadow: [
                            BoxShadow(color: AppTheme.successMid.withValues(alpha: 0.30),
                                blurRadius: 0, offset: const Offset(0, 2)),
                          ],
                        ),
                        child: Row(children: [
                          Container(
                            width: 24, height: 24,
                            decoration: BoxDecoration(
                                color: AppTheme.success, shape: BoxShape.circle,
                                boxShadow: [BoxShadow(color: AppTheme.successMid.withValues(alpha: 0.45),
                                    blurRadius: 0, offset: const Offset(0, 2))]),
                            child: const Center(child: AppIcon(Icons.check_rounded, color: Colors.white, size: 13)),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text('$correctKey. $correctText',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800,
                                    color: AppTheme.successMid)),
                          ),
                        ]),
                      ),
                    if (correctPlayers.isNotEmpty || wrongPlayers.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (correctPlayers.isNotEmpty)
                          Expanded(child: _PlayerGroup(players: correctPlayers, correct: true)),
                        if (correctPlayers.isNotEmpty && wrongPlayers.isNotEmpty)
                          const SizedBox(width: 8),
                        if (wrongPlayers.isNotEmpty)
                          Expanded(child: _PlayerGroup(players: wrongPlayers, correct: false)),
                      ]),
                    ],
                  ]),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

// ─── mini helpers ────────────────────────────────────────────

class _MiniChip extends StatelessWidget {
  final String label;
  final Color color;
  const _MiniChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: color.withValues(alpha: 0.22), width: 1),
    ),
    child: EmojiText(label,
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700,
            color: _darken(color, 0.10))),
  );
}

class _ScorePill extends StatelessWidget {
  final int count;
  final bool correct;
  const _ScorePill({required this.count, required this.correct});

  @override
  Widget build(BuildContext context) {
    final color = correct ? AppTheme.success : AppTheme.error;
    final icon  = correct ? '✓' : '✗';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.28), width: 1),
      ),
      child: Text('$icon $count',
          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800,
              color: _darken(color, 0.12))),
    );
  }
}

class _MiniArc extends StatelessWidget {
  final double value;
  final Color color;
  const _MiniArc({required this.value, required this.color});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0.0, end: value),
    duration: const Duration(milliseconds: 1200),
    curve: Curves.easeOutCubic,
    builder: (context, animValue, _) => SizedBox(
      width: 30, height: 30,
      child: Stack(alignment: Alignment.center, children: [
        CustomPaint(
          size: const Size(30, 30),
          painter: _ArcPainter(value: animValue, color: color),
        ),
        Text('${(animValue * 100).toInt()}',
            style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900,
                color: _darken(color, 0.12))),
      ]),
    ),
  );
}

class _ArcPainter extends CustomPainter {
  final double value;
  final Color color;
  const _ArcPainter({required this.value, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height / 2;
    final r = (size.width - 5) / 2;
    final track = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(Offset(cx, cy), r, track);
    if (value > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: r),
        -3.14159 / 2,
        2 * 3.14159 * value.clamp(0.0, 1.0),
        false, arc,
      );
    }
  }

  @override
  bool shouldRepaint(_ArcPainter o) => o.value != value;
}

class _PlayerGroup extends StatelessWidget {
  final List<String> players;
  final bool correct;
  const _PlayerGroup({required this.players, required this.correct});

  @override
  Widget build(BuildContext context) {
    final color = correct ? AppTheme.success : AppTheme.error;
    final dark  = _darken(color, 0.12);
    final label = correct ? '✓ Benar' : '✗ Salah';

    return Container(
      padding: const EdgeInsets.fromLTRB(9, 8, 9, 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.20), width: 1.2),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        EmojiText(label,
            style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900,
                letterSpacing: 0.5, color: dark.withValues(alpha: 0.70))),
        const SizedBox(height: 5),
        Wrap(spacing: 4, runSpacing: 4, children: players.map((name) =>
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: color.withValues(alpha: 0.25), width: 1),
              ),
              child: Text(name,
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: dark),
                  overflow: TextOverflow.ellipsis, maxLines: 1),
            )
        ).toList()),
      ]),
    );
  }
}