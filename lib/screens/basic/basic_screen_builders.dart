import '../../widgets/game_feature_widgets.dart' show PowerupBar;
import '../../widgets/message_actions.dart';
// lib/screens/basic/basic_screen_builders.dart
//
// ╔══════════════════════════════════════════════════════════╗
// ║  QUIZ ARENA — Screen Builders v4 🎮                      ║
// ║  Redesign: BOMBASTIC · Gamifikasi · Cerah & Eksplosif   ║
// ╚══════════════════════════════════════════════════════════╝

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:guessinchat/widgets/quiz_round_panel.dart';
import 'package:flutter/services.dart';

import 'package:guessinchat/models/chat_message.dart';
import 'basic_chat_screen.dart';
import 'basic_chat_widgets.dart';
import '../shared/quiz_constants.dart';
import 'package:guessinchat/app_theme.dart';
import 'package:guessinchat/theme/war_diary_theme.dart';
import 'package:guessinchat/widgets/game_art.dart';

// Helpers
Color _darken(Color c, [double amt = 0.18]) => HSLColor.fromColor(c)
    .withLightness((HSLColor.fromColor(c).lightness - amt).clamp(0.0, 1.0))
    .toColor();

extension BasicScreenBuilders on BasicChatScreenState {
  // ═══════════════════════════════════════════════════════════
  // APP BAR — thick accent stripe + animated room icon
  // ═══════════════════════════════════════════════════════════
  PreferredSizeWidget buildAppBar() {
    Color accent;
    try {
      accent = Color(int.parse(roomColor.replaceFirst('#', '0xFF')));
    } catch (_) {
      accent = AppTheme.primary;
    }
    final dark = _darken(accent);
    final compact = MediaQuery.sizeOf(context).width < 540;

    return PreferredSize(
      preferredSize: const Size.fromHeight(70),
      child: Container(
        decoration: BoxDecoration(
          color: WD.paper,
          border: const Border(bottom: BorderSide(color: WD.edge, width: 1.5)),
          boxShadow: [
            BoxShadow(
              color: WD.text.withValues(alpha: 0.10),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Garis tinta tipis berwarna aksen ruangan (pengganti strip gradien)
              Container(height: 3, color: accent.withValues(alpha: 0.75)),
              SizedBox(
                height: 64,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    children: [
                      // Back button
                      Tooltip(
                        message: 'Keluar ruang',
                        child: _NavButton(
                          icon: Icons.logout_rounded,
                          onTap: leaveRoomAndGoHome,
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Room icon — glossy tile
                      if (!compact) ...[
                        _GlossyIcon(
                          emoji: roomIcon,
                          accent: accent,
                          dark: dark,
                        ),
                        const SizedBox(width: 10),
                      ],

                      // Room info — tap for player list
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: showPlayersPanel,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: Text(
                                      roomName,
                                      style: WD.heading(
                                        size: 20,
                                        weight: FontWeight.w800,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (hostName.isNotEmpty && !compact) ...[
                                    const SizedBox(width: 7),
                                    Flexible(child: _HostBadge(name: hostName)),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 3),
                              buildPlayerStackIndicator(),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(width: 4),
                      // Ruang biasa: tidak ada tombol 🏆 tournament
                      if (isHost) ...[
                        const SizedBox(width: 4),
                        Tooltip(
                          message: 'Pengaturan host',
                          child: _NavButton(emoji: '⚙️', onTap: showHostMenu),
                        ),
                      ],
                      const SizedBox(width: 4),
                      Tooltip(
                        message: 'Papan skor',
                        child: _NavButton(
                          icon: Icons.leaderboard_rounded,
                          iconColor: accent,
                          onTap: showScoreboard,
                          accent: accent,
                        ),
                      ),
                      const SizedBox(width: 2),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Player stack indicator ────────────────────────────────
  Widget buildPlayerStackIndicator() {
    if (MediaQuery.sizeOf(context).width < 540) {
      return Text(
        onlinePlayers.isEmpty
            ? 'Menghubungkan…'
            : '${onlinePlayers.length} pemain online',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
      );
    }
    if (onlinePlayers.isEmpty) {
      return Row(
        children: [
          _PulseDot(color: AppTheme.textMuted),
          const SizedBox(width: 5),
          const Text(
            'Menghubungkan...',
            style: TextStyle(fontSize: 11, color: AppTheme.textHint),
          ),
        ],
      );
    }

    const maxShow = 4;
    final shown = onlinePlayers.take(maxShow).toList();
    final extra = onlinePlayers.length - maxShow;
    const sz = 22.0;
    const gap = 14.0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: sz + (shown.length - 1) * gap + (extra > 0 ? gap + 22 : 0),
          height: sz,
          child: Stack(
            children: [
              ...shown.asMap().entries.map((e) {
                final col = avatarColorForSender(e.value);
                final ini = initialsFor(e.value);
                final isEmoji =
                    ini.runes.length == 1 && ini.codeUnitAt(0) > 255;
                return Positioned(
                  left: e.key * gap,
                  child: Container(
                    width: sz,
                    height: sz,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [col, _darken(col)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: col.withValues(alpha: 0.35),
                          blurRadius: 4,
                          offset: const Offset(0, 1.5),
                        ),
                      ],
                    ),
                    child: Center(
                      child: isEmoji
                          ? EmojiArt(ini, size: 11)
                          : Text(
                              ini,
                              style: const TextStyle(
                                fontSize: 7.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                );
              }),
              if (extra > 0)
                Positioned(
                  left: shown.length * gap,
                  child: Container(
                    width: sz + 8,
                    height: sz,
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceSubtle,
                      borderRadius: BorderRadius.circular(sz),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Center(
                      child: Text(
                        '+$extra',
                        style: const TextStyle(
                          fontSize: 7.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 7),
        _PulseDot(color: AppTheme.online),
        const SizedBox(width: 4),
        Text(
          '${onlinePlayers.length} online',
          style: const TextStyle(
            fontSize: 11,
            color: AppTheme.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════
  // BANNER: Kuis / Turnamen
  // ═══════════════════════════════════════════════════════════
  Widget buildQuizHintBanner(bool quizOpen) {
    if (!quizOpen) return const SizedBox.shrink();

    Color accent;
    try {
      accent = Color(int.parse(roomColor.replaceFirst('#', '0xFF')));
    } catch (_) {
      accent = AppTheme.primary;
    }
    return _LiveQuizBanner(accent: accent);
  }

  // ═══════════════════════════════════════════════════════════
  // MESSAGE LIST
  // ═══════════════════════════════════════════════════════════
  Widget buildMessageList() {
    return StreamBuilder<List>(
      stream: messagesStream,
      builder: (ctx, snap) {
        if (snap.hasError) {
          return const Center(
            child: Text('Obrolan terputus. Periksa koneksi lalu masuk lagi.'),
          );
        }
        if (snap.connectionState == ConnectionState.waiting) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _SpinningLoader(),
                const SizedBox(height: 16),
                const TextBanner(
                  TextBanners.memuat,
                  width: 200,
                  label: 'Memuat arena...',
                ),
              ],
            ),
          );
        }

        final rawMessages = snap.data ?? [];
        WidgetsBinding.instance.addPostFrameCallback((_) => scrollToBottom());

        if (rawMessages.isNotEmpty) {
          if (!isHost) {
            final last = rawMessages.last;
            final isBot = last['is_bot'] == true;
            final lastText = (last['text'] as String? ?? '').toLowerCase();
            final looksLoading = isBot && lastText.contains('menyiapkan soal');
            final shouldLoad = looksLoading && activeQuiz == null;
            if (shouldLoad != nonHostBotLoading) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) setNonHostBotLoading(shouldLoad);
              });
            }
          }
          // Ruang biasa: hanya deteksi sinyal REQUEST kuis dari non-host ke host
          // (tidak ada sinyal PODIUM/START/RACE — itu khusus ruang turnamen)
          if (isHost) {
            for (int i = rawMessages.length - 1; i >= 0; i--) {
              final t = rawMessages[i]['text'] as String? ?? '';
              if (rawMessages[i]['is_bot'] == true &&
                  t.startsWith('🎯REQUEST:')) {
                final at = DateTime.tryParse(
                  rawMessages[i]['created_at'] ?? '',
                );
                if (at == null || at.isBefore(chatJoinedAt)) break;
                final msgId = rawMessages[i]['id']?.toString() ?? t;
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => handleQuizRequestMessage(t, msgId),
                );
                break;
              }
            }
          }
        }

        // Empty state — more playful
        if (rawMessages.isEmpty) {
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _FloatingEmptyState(),
                  const SizedBox(height: 20),
                  const Text(
                    'Arena masih sepi!',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primary.withValues(alpha: 0.08),
                          AppTheme.primaryLight.withValues(alpha: 0.04),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppTheme.primary.withValues(alpha: 0.15),
                      ),
                    ),
                    child: const EmojiText(
                      'Mulai obrolan atau tekan 🎯 untuk kuis!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.primaryDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final messages = rawMessages
            .map((m) => ChatMessage.fromJson(m))
            .toList();

        // Lebar pesan dibatasi agar nyaman dibaca di layar lebar
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView.builder(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
              itemCount: messages.length,
              itemBuilder: (ctx, i) {
                final msg = messages[i];
                if (msg.isBot) {
                  if (msg.senderId == 'bot_commentator') {
                    return CommentatorLine(msg.text);
                  }
                  if (msg.text.startsWith('📊RESULT:')) {
                    return QuizResultBubble(rawText: msg.text);
                  }
                  return const SizedBox.shrink();
                }
                final isMe = currentUserId.isNotEmpty
                    ? msg.isMe(currentUserId)
                    : (msg.sender == userName && !msg.isBot);

                final prevMsg = i > 0 ? messages[i - 1] : null;
                final nextMsg = i < messages.length - 1
                    ? messages[i + 1]
                    : null;
                final sameAsPrev =
                    prevMsg != null &&
                    !prevMsg.isBot &&
                    prevMsg.sender == msg.sender &&
                    msg.createdAt.difference(prevMsg.createdAt).inMinutes < 3;
                final sameAsNext =
                    nextMsg != null &&
                    !nextMsg.isBot &&
                    nextMsg.sender == msg.sender &&
                    nextMsg.createdAt.difference(msg.createdAt).inMinutes < 3;
                final showDate =
                    i == 0 ||
                    !_sameDay(messages[i - 1].createdAt, msg.createdAt);
                final topGap = (!sameAsPrev && i > 0) ? 6.0 : 0.0;

                return Column(
                  children: [
                    if (showDate) _DateDivider(date: msg.createdAt),
                    if (topGap > 0) SizedBox(height: topGap),
                    MessageActions(
                      message: msg,
                      playerName: userName,
                      isMe: isMe,
                      child: MessageBubble(
                        msg: msg,
                        isMe: isMe,
                        avatarColor: avatarColorForSender(msg.sender),
                        initials: initialsFor(msg.sender),
                        avatarFrame: avatarFrameForSender(msg.sender),
                        onAvatarTap: () =>
                            showPlayerProfileFromChat(msg.sender, msg.senderId),
                        isGrouped: sameAsPrev,
                        isLastInGroup: !sameAsNext,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // ═══════════════════════════════════════════════════════════
  // BOT LOADING BANNER — pulsing AI brain style
  // ═══════════════════════════════════════════════════════════
  Widget buildBotBanner() {
    Color accent;
    try {
      accent = Color(int.parse(roomColor.replaceFirst('#', '0xFF')));
    } catch (_) {
      accent = AppTheme.primary;
    }
    final dark = _darken(accent);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            accent.withValues(alpha: 0.10),
            accent.withValues(alpha: 0.04),
          ],
        ),
        border: Border(
          bottom: BorderSide(color: accent.withValues(alpha: 0.22), width: 1.5),
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.10),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // AI icon — glossy
          _GlossyIcon(emoji: '✨', accent: accent, dark: dark, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const TextBanner(
                  TextBanners.aiBerpikir,
                  width: 130,
                  label: 'AI sedang menyiapkan soal...',
                ),
                const SizedBox(height: 6),
                _BouncingDots(color: accent),
              ],
            ),
          ),
          // Pulsing brain
          const _PulsingEmoji(emoji: '🧠', size: 24),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // QUIZ PANEL — full game-show redesign
  // ═══════════════════════════════════════════════════════════
  Widget buildQuizPanel() {
    final quiz = activeQuiz!;
    final difficulty = (quiz['difficulty'] as String? ?? selectedDifficultyKey)
        .toLowerCase();
    final label = switch (difficulty) {
      'sulit' => 'Sulit',
      'sedang' => 'Sedang',
      _ => 'Mudah',
    };
    return QuizRoundPanel(
      spectator: spectator,
      blocked: !canPlay,
      submitting: submitting,
      hiddenKeys: hiddenKeys,
      tools: inventory.isEmpty
          ? null
          : PowerupBar(
              amounts: inventory,
              active: usedItems,
              onUse: canPlay ? activateItem : null,
            ),
      roundId: quiz['id'] ?? 'quiz',
      question: quiz['question'] as String? ?? '',
      options: quizOptionTexts(quiz['options']),
      correctKey: quiz['correct_key'] as String? ?? '',
      selectedKey: myChosenKey,
      hasAnswered: hasAnswered,
      closed: quiz['status'] == 'closed',
      secondsLeft: secondsLeft,
      durationSeconds: roundSeconds,
      onAnswer: submitAnswer,
      answers: quizAnswers,
      details:
          '$selectedCategoryLabel · $label · +${kDifficultyPoints[difficulty] ?? 1} poin',
      extra: currentStreak >= 2
          ? Align(
              alignment: Alignment.centerLeft,
              child: StreakBadge(
                streak: currentStreak,
                multiplierText: streakMultiplierText(currentStreak),
              ),
            )
          : null,
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// LOCAL WIDGETS
// ═══════════════════════════════════════════════════════════════

/// Live quiz banner
class _LiveQuizBanner extends StatefulWidget {
  final Color accent;
  const _LiveQuizBanner({required this.accent});

  @override
  State<_LiveQuizBanner> createState() => _LiveQuizBannerState();
}

class _LiveQuizBannerState extends State<_LiveQuizBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = _darken(widget.accent);
    return AnimatedBuilder(
      animation: _pulse,
      builder: (_, _) => Container(
        padding: const EdgeInsets.fromLTRB(14, 9, 14, 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              widget.accent.withValues(alpha: 0.10),
              widget.accent.withValues(alpha: 0.03),
            ],
          ),
          border: Border(
            bottom: BorderSide(
              color: widget.accent.withValues(alpha: 0.22),
              width: 1.5,
            ),
          ),
        ),
        child: Row(
          children: [
            // Live dot
            Container(
              width: 10 + _pulse.value * 3,
              height: 10 + _pulse.value * 3,
              decoration: BoxDecoration(
                color: AppTheme.error,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.error.withValues(
                      alpha: 0.3 + _pulse.value * 0.35,
                    ),
                    blurRadius: 6 + _pulse.value * 4,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'LIVE',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.error,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: EmojiText(
                '⚡ Kuis sedang berlangsung!',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: dark,
                  letterSpacing: 0.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Glossy icon tile — reusable
class _GlossyIcon extends StatelessWidget {
  final String emoji;
  final Color accent;
  final Color dark;
  final double size;

  const _GlossyIcon({
    required this.emoji,
    required this.accent,
    required this.dark,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [accent, dark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: [
          BoxShadow(
            color: dark.withValues(alpha: 0.5),
            blurRadius: 0,
            offset: const Offset(0, 3),
          ),
          BoxShadow(
            color: accent.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: size * 0.4,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.3),
                    Colors.white.withValues(alpha: 0.0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(size * 0.3),
                ),
              ),
            ),
          ),
          Center(child: EmojiArt(emoji, size: size * 0.48)),
        ],
      ),
    );
  }
}

/// Nav button for appbar
class _NavButton extends StatefulWidget {
  final VoidCallback onTap;
  final IconData? icon;
  final Color? iconColor;
  final String? emoji;
  final Color? accent;

  const _NavButton({
    required this.onTap,
    this.icon,
    this.iconColor,
    this.emoji,
    this.accent,
  });

  @override
  State<_NavButton> createState() => _NavButtonState();
}

class _NavButtonState extends State<_NavButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _press = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
    );
    _scale = Tween<double>(
      begin: 1.0,
      end: 0.88,
    ).animate(CurvedAnimation(parent: _press, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasAccent = widget.accent != null;
    final ac = widget.accent ?? AppTheme.primary;

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        _press.forward().then((_) => _press.reverse());
        widget.onTap();
      },
      onTapDown: (_) => _press.forward(),
      onTapCancel: () => _press.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: hasAccent
                ? ac.withValues(alpha: 0.08)
                : const Color(0xFFF5F7FA),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: hasAccent
                  ? ac.withValues(alpha: 0.25)
                  : const Color(0xFFE2E8F0),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: hasAccent
                    ? _darken(ac).withValues(alpha: 0.22)
                    : Colors.black.withValues(alpha: 0.05),
                blurRadius: 0,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: widget.icon != null
                ? AppIcon(
                    widget.icon,
                    size: 18,
                    color:
                        widget.iconColor ??
                        (hasAccent ? ac : AppTheme.textPrimary),
                  )
                : EmojiArt(widget.emoji ?? '', size: 20),
          ),
        ),
      ),
    );
  }
}

/// Host badge
class _HostBadge extends StatelessWidget {
  final String name;
  const _HostBadge({required this.name});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [
          AppTheme.warningAmber.withValues(alpha: 0.18),
          AppTheme.warningAmber.withValues(alpha: 0.08),
        ],
      ),
      borderRadius: BorderRadius.circular(7),
      border: Border.all(color: AppTheme.warningAmber.withValues(alpha: 0.38)),
      boxShadow: [
        BoxShadow(
          color: AppTheme.warningAmber.withValues(alpha: 0.22),
          blurRadius: 0,
          offset: const Offset(0, 1.5),
        ),
      ],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const EmojiText('👑', style: TextStyle(fontSize: 9)),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: AppTheme.warningBrown,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Pulsing dot indicator
class _PulseDot extends StatefulWidget {
  final Color color;
  const _PulseDot({required this.color});

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _a;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..repeat(reverse: true);
    _a = Tween<double>(
      begin: 0.3,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _a,
    child: Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        color: widget.color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: widget.color.withValues(alpha: 0.5), blurRadius: 4),
        ],
      ),
    ),
  );
}

/// Date divider — pill style
class _DateDivider extends StatelessWidget {
  final DateTime date;
  const _DateDivider({required this.date});

  String _label() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);
    if (d == today) return 'Hari ini';
    if (d == today.subtract(const Duration(days: 1))) return 'Kemarin';
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Divider(
              color: AppTheme.border.withValues(alpha: 0.6),
              thickness: 1,
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.border),
            ),
            child: Text(
              _label(),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppTheme.textHint,
              ),
            ),
          ),
          Expanded(
            child: Divider(
              color: AppTheme.border.withValues(alpha: 0.6),
              thickness: 1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bouncing dots loader
class _BouncingDots extends StatefulWidget {
  final Color color;
  const _BouncingDots({required this.color});

  @override
  State<_BouncingDots> createState() => _BouncingDotsState();
}

class _BouncingDotsState extends State<_BouncingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(4, (i) {
          final offset = sin(
            (_ctrl.value * 2 * pi) - (i * pi / 3),
          ).clamp(-1.0, 1.0);
          return Container(
            margin: const EdgeInsets.only(right: 4),
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: widget.color.withValues(
                alpha: 0.3 + (offset + 1) / 2 * 0.7,
              ),
              shape: BoxShape.circle,
            ),
            transform: Matrix4.translationValues(0, -offset * 4, 0),
          );
        }),
      ),
    );
  }
}

/// Spinning loader — replaces plain CircularProgressIndicator
class _SpinningLoader extends StatefulWidget {
  @override
  State<_SpinningLoader> createState() => _SpinningLoaderState();
}

class _SpinningLoaderState extends State<_SpinningLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _spin,
      builder: (_, child) =>
          Transform.rotate(angle: _spin.value * 2 * pi, child: child),
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.primary.withValues(alpha: 0.12),
              AppTheme.primaryLight.withValues(alpha: 0.05),
            ],
          ),
          shape: BoxShape.circle,
          border: Border.all(
            color: AppTheme.primary.withValues(alpha: 0.2),
            width: 2,
          ),
        ),
        child: const Center(
          child: EmojiText('⚡', style: TextStyle(fontSize: 26)),
        ),
      ),
    );
  }
}

/// Floating empty state animation
class _FloatingEmptyState extends StatefulWidget {
  @override
  State<_FloatingEmptyState> createState() => _FloatingEmptyStateState();
}

class _FloatingEmptyStateState extends State<_FloatingEmptyState>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float;
  late final Animation<double> _offset;

  @override
  void initState() {
    super.initState();
    _float = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
    _offset = Tween<double>(
      begin: -8.0,
      end: 8.0,
    ).animate(CurvedAnimation(parent: _float, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _offset,
      builder: (_, child) =>
          Transform.translate(offset: Offset(0, _offset.value), child: child),
      child: Container(
        width: 108,
        height: 108,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.primary.withValues(alpha: 0.10),
              AppTheme.primaryLight.withValues(alpha: 0.04),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          shape: BoxShape.circle,
          border: Border.all(
            color: AppTheme.primary.withValues(alpha: 0.14),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primary.withValues(alpha: 0.12),
              blurRadius: 24,
              spreadRadius: 4,
            ),
          ],
        ),
        child: const Center(child: FoxArt(FoxPose.happy, size: 78)),
      ),
    );
  }
}

/// Pulsing emoji
class _PulsingEmoji extends StatefulWidget {
  final String emoji;
  final double size;
  const _PulsingEmoji({required this.emoji, required this.size});

  @override
  State<_PulsingEmoji> createState() => _PulsingEmojiState();
}

class _PulsingEmojiState extends State<_PulsingEmoji>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _scale = Tween<double>(
      begin: 0.85,
      end: 1.15,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: _scale,
    child: EmojiText(widget.emoji, style: TextStyle(fontSize: widget.size)),
  );
}
