// lib/screens/chat/chat_screen_builders.dart
//
// ╔══════════════════════════════════════════════════════════╗
// ║  QUIZ ARENA — Screen Builders v4 🎮                      ║
// ║  Redesign: BOMBASTIC · Gamifikasi · Cerah & Eksplosif   ║
// ╚══════════════════════════════════════════════════════════╝

import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:guessinchat/models/chat_message.dart';
import 'basic_chat_screen.dart';
import 'basic_chat_widgets.dart';
import '../shared/quiz_constants.dart';
import 'package:guessinchat/app_theme.dart';

// Helpers
Color _darken(Color c, [double amt = 0.18]) =>
    HSLColor.fromColor(c)
        .withLightness((HSLColor.fromColor(c).lightness - amt).clamp(0.0, 1.0))
        .toColor();

Color _lighten(Color c, [double amt = 0.12]) =>
    HSLColor.fromColor(c)
        .withLightness((HSLColor.fromColor(c).lightness + amt).clamp(0.0, 1.0))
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
    final light = _lighten(accent, 0.08);
    final compact = MediaQuery.sizeOf(context).width < 420;

    return PreferredSize(
      preferredSize: const Size.fromHeight(68),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
                color: accent.withValues(alpha: 0.10),
                blurRadius: 0,
                offset: const Offset(0, 3)),
            BoxShadow(
                color: AppTheme.shadow.withValues(alpha: 0.06),
                blurRadius: 14,
                offset: const Offset(0, 2)),
          ],
        ),
        child: SafeArea(
          bottom: false,
          child: Column(children: [
            // Thick gradient stripe
            Container(
              height: 4,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [light, accent, dark, accent, light]),
              ),
            ),
            SizedBox(
              height: 64,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(children: [
                  // Back button
                  _NavButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: leaveRoomAndGoHome,
                  ),
                  const SizedBox(width: 8),

                  // Room icon — glossy tile
                  if (!compact) ...[
                    _GlossyIcon(emoji: roomIcon, accent: accent, dark: dark),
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
                          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                            Flexible(
                              child: Text(roomName,
                                  style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w900,
                                      color: AppTheme.textPrimary,
                                      letterSpacing: -0.4),
                                  overflow: TextOverflow.ellipsis),
                            ),
                            if (hostName.isNotEmpty && !compact) ...[
                              const SizedBox(width: 7),
                              _HostBadge(name: hostName),
                            ],
                          ]),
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
                    _NavButton(emoji: '⚙️', onTap: showHostMenu),
                  ],
                  const SizedBox(width: 4),
                  _NavButton(
                    icon: Icons.leaderboard_rounded,
                    iconColor: accent,
                    onTap: showScoreboard,
                    accent: accent,
                  ),
                  const SizedBox(width: 2),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // ── Player stack indicator ────────────────────────────────
  Widget buildPlayerStackIndicator() {
    if (MediaQuery.sizeOf(context).width < 420) {
      return Text(
        onlinePlayers.isEmpty ? 'Menghubungkan…' : '${onlinePlayers.length} pemain online',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
      );
    }
    if (onlinePlayers.isEmpty) {
      return Row(children: [
        _PulseDot(color: AppTheme.textMuted),
        const SizedBox(width: 5),
        const Text('Menghubungkan...',
            style: TextStyle(fontSize: 11, color: AppTheme.textHint)),
      ]);
    }

    const maxShow = 4;
    final shown = onlinePlayers.take(maxShow).toList();
    final extra = onlinePlayers.length - maxShow;
    const sz = 22.0;
    const gap = 14.0;

    return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      SizedBox(
        width: sz + (shown.length - 1) * gap + (extra > 0 ? gap + 22 : 0),
        height: sz,
        child: Stack(children: [
          ...shown.asMap().entries.map((e) {
            final col = avatarColorForSender(e.value);
            final ini = initialsFor(e.value);
            final isEmoji = ini.runes.length == 1 && ini.codeUnitAt(0) > 255;
            return Positioned(
              left: e.key * gap,
              child: Container(
                width: sz,
                height: sz,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [col, _darken(col)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(color: col.withValues(alpha: 0.35),
                        blurRadius: 4, offset: const Offset(0, 1.5))
                  ],
                ),
                child: Center(
                  child: Text(ini,
                      style: TextStyle(
                          fontSize: isEmoji ? 11 : 7.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white)),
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
                  child: Text('+$extra',
                      style: const TextStyle(fontSize: 7.5,
                          fontWeight: FontWeight.w800, color: AppTheme.textSecondary)),
                ),
              ),
            ),
        ]),
      ),
      const SizedBox(width: 7),
      _PulseDot(color: AppTheme.online),
      const SizedBox(width: 4),
      Text('${onlinePlayers.length} online',
          style: const TextStyle(
              fontSize: 11, color: AppTheme.textSecondary, fontWeight: FontWeight.w600)),
    ]);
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
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: messagesStream,
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              _SpinningLoader(),
              const SizedBox(height: 16),
              const Text('Memuat arena...',
                  style: TextStyle(fontSize: 13, color: AppTheme.textHint,
                      fontWeight: FontWeight.w600)),
            ]),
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
              if (t.startsWith('🎯REQUEST:')) {
                final msgId = rawMessages[i]['id']?.toString() ?? t;
                WidgetsBinding.instance
                    .addPostFrameCallback((_) => handleQuizRequestMessage(t, msgId));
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
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                _FloatingEmptyState(),
                const SizedBox(height: 20),
                const Text('Arena masih sepi!',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900,
                        color: AppTheme.textPrimary, letterSpacing: -0.5)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      AppTheme.primary.withValues(alpha: 0.08),
                      AppTheme.primaryLight.withValues(alpha: 0.04),
                    ]),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.primary.withValues(alpha: 0.15)),
                  ),
                  child: const Text('Mulai obrolan atau tekan 🎯 untuk kuis!',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppTheme.primaryDark,
                          fontWeight: FontWeight.w600)),
                ),
              ]),
            ),
          );
        }

        final messages = rawMessages.map((m) => ChatMessage.fromJson(m)).toList();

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
                  if (msg.text.startsWith('📊RESULT:')) {
                    return QuizResultBubble(rawText: msg.text);
                  }
                  return const SizedBox.shrink();
                }
                final isMe = currentUserId.isNotEmpty
                    ? msg.isMe(currentUserId)
                    : (msg.sender == userName && !msg.isBot);

                final prevMsg = i > 0 ? messages[i - 1] : null;
                final nextMsg = i < messages.length - 1 ? messages[i + 1] : null;
                final sameAsPrev = prevMsg != null &&
                    !prevMsg.isBot &&
                    prevMsg.sender == msg.sender &&
                    msg.createdAt.difference(prevMsg.createdAt).inMinutes < 3;
                final sameAsNext = nextMsg != null &&
                    !nextMsg.isBot &&
                    nextMsg.sender == msg.sender &&
                    nextMsg.createdAt.difference(msg.createdAt).inMinutes < 3;
                final showDate = i == 0 ||
                    !_sameDay(messages[i - 1].createdAt, msg.createdAt);
                final topGap = (!sameAsPrev && i > 0) ? 6.0 : 0.0;

                return Column(children: [
                  if (showDate) _DateDivider(date: msg.createdAt),
                  if (topGap > 0) SizedBox(height: topGap),
                  MessageBubble(
                    msg: msg,
                    isMe: isMe,
                    avatarColor: avatarColorForSender(msg.sender),
                    initials: initialsFor(msg.sender),
                    avatarFrame: avatarFrameForSender(msg.sender),
                    onAvatarTap: () => showPlayerProfileFromChat(msg.sender, msg.senderId),
                    isGrouped: sameAsPrev,
                    isLastInGroup: !sameAsNext,
                  ),
                ]);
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
        gradient: LinearGradient(colors: [
          accent.withValues(alpha: 0.10),
          accent.withValues(alpha: 0.04),
        ]),
        border: Border(bottom: BorderSide(color: accent.withValues(alpha: 0.22), width: 1.5)),
        boxShadow: [
          BoxShadow(color: accent.withValues(alpha: 0.10),
              blurRadius: 12, offset: const Offset(0, 3))
        ],
      ),
      child: Row(children: [
        // AI icon — glossy
        _GlossyIcon(emoji: '✨', accent: accent, dark: dark, size: 36),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('AI sedang menyiapkan soal...',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: dark)),
            const SizedBox(height: 6),
            _BouncingDots(color: accent),
          ]),
        ),
        // Pulsing brain
        _PulsingEmoji(emoji: '🧠', size: 24),
      ]),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // QUIZ PANEL — full game-show redesign
  // ═══════════════════════════════════════════════════════════
  Widget buildQuizPanel() {
    final quiz = activeQuiz!;
    final question = quiz['question'] as String;
    // quiz['options'] bisa berupa JSON String (dari DB query) atau Map/List (dari realtime)
    final dynamic rawOptions = quiz['options'];
    final List<String> options;
    if (rawOptions is String) {
      // Disimpan sebagai JSON string: decode dulu
      final decoded = jsonDecode(rawOptions);
      if (decoded is Map) {
        // Format Map {"A":"..","B":"..","C":"..","D":".."} → list "A. ..."
        options = ['A', 'B', 'C', 'D']
            .where((k) => decoded.containsKey(k))
            .map((k) => '$k. ${decoded[k]}')
            .toList();
      } else {
        options = List<String>.from(decoded as List);
      }
    } else if (rawOptions is Map) {
      options = ['A', 'B', 'C', 'D']
          .where((k) => rawOptions.containsKey(k))
          .map((k) => '$k. ${rawOptions[k]}')
          .toList();
    } else {
      options = List<String>.from(rawOptions as List);
    }
    final correctKey = quiz['correct_key'] as String;
    final bool isClosed = quiz['status'] == 'closed';
    final int answeredCount = quizAnswers.length;
    final String diffKey =
    (activeQuiz?['difficulty'] as String? ?? selectedDifficultyKey).toLowerCase();

    Color accent;
    try {
      accent = Color(int.parse(roomColor.replaceFirst('#', '0xFF')));
    } catch (_) {
      accent = AppTheme.primary;
    }
    final dark = _darken(accent);

    final screenH = MediaQuery.of(context).size.height;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    final (Color diffColor, String diffEmoji, String diffLabel) = switch (diffKey) {
      'sulit' => (AppTheme.error, '🔥', 'HARD'),
      'sedang' => (AppTheme.orange, '⚡', 'MED'),
      _ => (AppTheme.success, '⭐', 'EASY'),
    };

    return Container(
      constraints: BoxConstraints(maxHeight: screenH * 0.82),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(color: AppTheme.shadow.withValues(alpha: 0.16),
              blurRadius: 36, offset: const Offset(0, -8)),
          BoxShadow(color: accent.withValues(alpha: 0.10),
              blurRadius: 24, offset: const Offset(0, -6)),
        ],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Drag handle + accent
        Column(children: [
          const SizedBox(height: 10),
          Center(
            child: Container(
              width: 44, height: 5,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [accent, dark]),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ]),

        // Panel header — game-show style
        Container(
          margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [accent.withValues(alpha: 0.08), accent.withValues(alpha: 0.02)],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent.withValues(alpha: 0.18), width: 1.5),
          ),
          child: Row(children: [
            // Status / category chips
            Expanded(
              child: Wrap(spacing: 6, runSpacing: 5,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _QuizChip(
                      label: isClosed ? '✅ Selesai' : selectedCategoryLabel,
                      color: isClosed ? AppTheme.success : accent,
                      solid: isClosed,
                    ),
                    if (!isClosed)
                      _QuizChip(
                        label: '$diffEmoji +${kDifficultyPoints[diffKey] ?? 1}',
                        color: diffColor,
                      ),
                    if (!isClosed && currentStreak >= 2)
                      StreakBadge(
                          streak: currentStreak,
                          multiplierText: streakMultiplierText(currentStreak)),
                  ]),
            ),
            const SizedBox(width: 8),
            // Right side: answered count + timer
            Row(mainAxisSize: MainAxisSize.min, children: [
              // Answer count chip
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceSubtle,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Text('👥', style: TextStyle(fontSize: 11)),
                  const SizedBox(width: 4),
                  Text('$answeredCount',
                      style: const TextStyle(fontSize: 12,
                          color: AppTheme.textSecondary, fontWeight: FontWeight.w800)),
                ]),
              ),
              if (!isClosed) ...[
                const SizedBox(width: 8),
                TimerBadge(secondsLeft: secondsLeft, shakeAnim: timerShakeOffset, diffKey: diffKey),
              ],
            ]),
          ]),
        ),

        const SizedBox(height: 12),

        // Scrollable body
        Flexible(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(14, 0, 14, bottomPad + 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Question card — bold, prominent
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      accent.withValues(alpha: 0.09),
                      accent.withValues(alpha: 0.02),
                    ],
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: accent.withValues(alpha: 0.22), width: 1.5),
                  boxShadow: [
                    BoxShadow(color: accent.withValues(alpha: 0.08),
                        blurRadius: 14, offset: const Offset(0, 4)),
                  ],
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  // SOAL label
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [accent, dark]),
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [BoxShadow(color: dark.withValues(alpha: 0.45),
                            blurRadius: 0, offset: const Offset(0, 2))],
                      ),
                      child: const Text('❓ SOAL',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900,
                              color: Colors.white, letterSpacing: 0.8)),
                    ),
                    const SizedBox(width: 8),
                    // Difficulty badge inline
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: diffColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: diffColor.withValues(alpha: 0.25)),
                      ),
                      child: Text('$diffEmoji $diffLabel',
                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800,
                              color: diffColor)),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  Text(question,
                      style: TextStyle(
                          fontSize: MediaQuery.sizeOf(context).width >= 900 ? 18 : 16,
                          fontWeight: FontWeight.w700,
                          height: 1.5, color: AppTheme.textPrimary,
                          letterSpacing: -0.1, decoration: TextDecoration.none)),
                ]),
              ),
              const SizedBox(height: 16),

              // Options
              AnimatedBuilder(
                animation: shakeAnim,
                builder: (ctx, child) {
                  final dx = doShake ? sin(shakeOffset.value * pi * 6) * 7.0 : 0.0;
                  return Transform.translate(offset: Offset(dx, 0), child: child);
                },
                child: LayoutBuilder(builder: (ctx, bc) {
                  // Panel lebar → pilihan jawaban 2 kolom
                  final twoCol = bc.maxWidth >= 560;
                  final itemW = twoCol ? (bc.maxWidth - 12) / 2 : bc.maxWidth;
                  return Wrap(
                    spacing: 12,
                    children: options.map((opt) {
                      final key = opt.split('.').first.trim();
                      final label = opt.substring(opt.indexOf('.') + 1).trim();
                      return SizedBox(width: itemW, child: OptionButton(
                        optionKey: key,
                        label: label,
                        correctKey: correctKey,
                        myChosenKey: myChosenKey,
                        hasAnswered: hasAnswered,
                        isClosed: isClosed,
                        onTap: () => submitAnswer(key),
                        accentColor: accent,
                      ));
                    }).toList(),
                  );
                }),
              ),

              // Waiting state — nicer
              if (hasAnswered && !isClosed)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: _WaitingForPlayers(accent: accent),
                ),

              // Results table after closed
              if (isClosed && quizAnswers.isNotEmpty) ...[
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(child: Divider(color: accent.withValues(alpha: 0.15), height: 1)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [accent, dark]),
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [BoxShadow(color: dark.withValues(alpha: 0.45),
                            blurRadius: 0, offset: const Offset(0, 2))],
                      ),
                      child: const Text('📋 HASIL',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900,
                              letterSpacing: 1.2, color: Colors.white)),
                    ),
                  ),
                  Expanded(child: Divider(color: accent.withValues(alpha: 0.15), height: 1)),
                ]),
                const SizedBox(height: 12),
                ...quizAnswers.map((a) {
                  final correct = a['is_correct'] == true;
                  final chosen = a['chosen_key'] as String? ?? '';
                  final name = a['player_name'] as String? ?? '';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: correct
                              ? [const Color(0xFFF0FDF4), const Color(0xFFDCFCE7)]
                              : [const Color(0xFFFFF1F2), const Color(0xFFFFE4E6)],
                          begin: Alignment.topLeft, end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: (correct ? AppTheme.success : AppTheme.error)
                              .withValues(alpha: 0.35),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: (correct ? AppTheme.success : AppTheme.error)
                                .withValues(alpha: 0.12),
                            blurRadius: 8, offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(children: [
                        // Correct/wrong indicator
                        Container(
                          width: 32, height: 32,
                          decoration: BoxDecoration(
                            color: correct ? AppTheme.success : AppTheme.error,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                  color: (correct ? AppTheme.success : AppTheme.error)
                                      .withValues(alpha: 0.4),
                                  blurRadius: 8)
                            ],
                          ),
                          child: Center(
                            child: Icon(
                              correct ? Icons.check_rounded : Icons.close_rounded,
                              color: Colors.white, size: 17,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(name,
                              style: TextStyle(
                                  fontSize: 13.5, fontWeight: FontWeight.w700,
                                  color: correct ? AppTheme.successMid : AppTheme.errorDark),
                              overflow: TextOverflow.ellipsis),
                        ),
                        // Chosen key badge
                        Container(
                          width: 32, height: 32,
                          decoration: BoxDecoration(
                            color: (correct ? AppTheme.success : AppTheme.error)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: (correct ? AppTheme.success : AppTheme.error)
                                    .withValues(alpha: 0.35)),
                          ),
                          child: Center(
                            child: Text(chosen,
                                style: TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w900,
                                    color: correct ? AppTheme.success : AppTheme.error)),
                          ),
                        ),
                      ]),
                    ),
                  );
                }),
              ],
            ]),
          ),
        ),
      ]),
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
        vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat(reverse: true);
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
      builder: (_, __) => Container(
        padding: const EdgeInsets.fromLTRB(14, 9, 14, 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            widget.accent.withValues(alpha: 0.10),
            widget.accent.withValues(alpha: 0.03),
          ]),
          border: Border(bottom: BorderSide(
              color: widget.accent.withValues(alpha: 0.22), width: 1.5)),
        ),
        child: Row(children: [
          // Live dot
          Container(
            width: 10 + _pulse.value * 3,
            height: 10 + _pulse.value * 3,
            decoration: BoxDecoration(
              color: AppTheme.error,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: AppTheme.error.withValues(alpha: 0.3 + _pulse.value * 0.35),
                    blurRadius: 6 + _pulse.value * 4, spreadRadius: 1)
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
            child: const Text('LIVE',
                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900,
                    color: AppTheme.error, letterSpacing: 1.2)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text('⚡ Kuis sedang berlangsung!',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700,
                    color: dark, letterSpacing: 0.1)),
          ),
        ]),
      ),
    );
  }
}

/// Waiting for other players widget
class _WaitingForPlayers extends StatefulWidget {
  final Color accent;
  const _WaitingForPlayers({required this.accent});

  @override
  State<_WaitingForPlayers> createState() => _WaitingForPlayersState();
}

class _WaitingForPlayersState extends State<_WaitingForPlayers>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          widget.accent.withValues(alpha: 0.07),
          widget.accent.withValues(alpha: 0.02),
        ]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: widget.accent.withValues(alpha: 0.18)),
      ),
      child: Row(children: [
        AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            return Row(mainAxisSize: MainAxisSize.min, children: List.generate(3, (i) {
              final offset = sin((_ctrl.value * 2 * pi) - (i * pi / 3)).clamp(-1.0, 1.0);
              return Container(
                margin: const EdgeInsets.only(right: 4),
                width: 7, height: 7,
                decoration: BoxDecoration(
                  color: widget.accent.withValues(alpha: 0.3 + (offset + 1) / 2 * 0.7),
                  shape: BoxShape.circle,
                ),
                transform: Matrix4.translationValues(0, -offset * 4, 0),
              );
            }));
          },
        ),
        const SizedBox(width: 10),
        Text('Jawaban terkirim! Menunggu pemain lain...',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600,
                color: _darken(widget.accent).withValues(alpha: 0.75))),
        const Spacer(),
        const Text('✅', style: TextStyle(fontSize: 16)),
      ]),
    );
  }
}

/// Glossy icon tile — reusable
class _GlossyIcon extends StatelessWidget {
  final String emoji;
  final Color accent;
  final Color dark;
  final double size;

  const _GlossyIcon(
      {required this.emoji, required this.accent, required this.dark, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [accent, dark],
            begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: [
          BoxShadow(color: dark.withValues(alpha: 0.5),
              blurRadius: 0, offset: const Offset(0, 3)),
          BoxShadow(color: accent.withValues(alpha: 0.3),
              blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Stack(children: [
        Positioned(
          top: 0, left: 0, right: 0,
          child: Container(
            height: size * 0.4,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                Colors.white.withValues(alpha: 0.3),
                Colors.white.withValues(alpha: 0.0),
              ], begin: Alignment.topCenter, end: Alignment.bottomCenter),
              borderRadius: BorderRadius.vertical(top: Radius.circular(size * 0.3)),
            ),
          ),
        ),
        Center(child: Text(emoji, style: TextStyle(fontSize: size * 0.44))),
      ]),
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
    this.icon, this.iconColor, this.emoji, this.accent,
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
    _press = AnimationController(vsync: this, duration: const Duration(milliseconds: 80));
    _scale = Tween<double>(begin: 1.0, end: 0.88)
        .animate(CurvedAnimation(parent: _press, curve: Curves.easeOut));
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
          width: 44, height: 44,
          decoration: BoxDecoration(
            color: hasAccent ? ac.withValues(alpha: 0.08) : const Color(0xFFF5F7FA),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: hasAccent ? ac.withValues(alpha: 0.25) : const Color(0xFFE2E8F0),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: hasAccent
                    ? _darken(ac).withValues(alpha: 0.22)
                    : Colors.black.withValues(alpha: 0.05),
                blurRadius: 0, offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: widget.icon != null
                ? Icon(widget.icon, size: 18,
                color: widget.iconColor ?? (hasAccent ? ac : AppTheme.textPrimary))
                : Text(widget.emoji ?? '', style: const TextStyle(fontSize: 18)),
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
      gradient: LinearGradient(colors: [
        AppTheme.warningAmber.withValues(alpha: 0.18),
        AppTheme.warningAmber.withValues(alpha: 0.08),
      ]),
      borderRadius: BorderRadius.circular(7),
      border: Border.all(color: AppTheme.warningAmber.withValues(alpha: 0.38)),
      boxShadow: [
        BoxShadow(color: AppTheme.warningAmber.withValues(alpha: 0.22),
            blurRadius: 0, offset: const Offset(0, 1.5))
      ],
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      const Text('👑', style: TextStyle(fontSize: 9)),
      const SizedBox(width: 3),
      Text(name,
          style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w800,
              color: AppTheme.warningBrown)),
    ]),
  );
}

/// Pulsing dot indicator
class _PulseDot extends StatefulWidget {
  final Color color;
  const _PulseDot({required this.color});

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _a;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 950))
      ..repeat(reverse: true);
    _a = Tween<double>(begin: 0.3, end: 1.0)
        .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _a,
    child: Container(
        width: 7, height: 7,
        decoration: BoxDecoration(
          color: widget.color, shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: widget.color.withValues(alpha: 0.5), blurRadius: 4)],
        )),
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
      child: Row(children: [
        Expanded(child: Divider(
            color: AppTheme.border.withValues(alpha: 0.6), thickness: 1)),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.border),
          ),
          child: Text(_label(),
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                  color: AppTheme.textHint)),
        ),
        Expanded(child: Divider(
            color: AppTheme.border.withValues(alpha: 0.6), thickness: 1)),
      ]),
    );
  }
}

/// Quiz chip label
class _QuizChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool solid;
  const _QuizChip({required this.label, required this.color, this.solid = false});

  @override
  Widget build(BuildContext context) {
    final dark = _darken(color, 0.15);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5.5),
      decoration: BoxDecoration(
        gradient: solid ? LinearGradient(colors: [color, dark]) : null,
        color: solid ? null : color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: solid ? null : Border.all(color: color.withValues(alpha: 0.28)),
        boxShadow: solid
            ? [BoxShadow(color: dark.withValues(alpha: 0.48),
            blurRadius: 0, offset: const Offset(0, 2))]
            : null,
      ),
      child: Text(label,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
              color: solid ? Colors.white : color)),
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
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(4, (i) {
          final offset = sin((_ctrl.value * 2 * pi) - (i * pi / 3)).clamp(-1.0, 1.0);
          return Container(
            margin: const EdgeInsets.only(right: 4),
            width: 7, height: 7,
            decoration: BoxDecoration(
              color: widget.color.withValues(alpha: 0.3 + (offset + 1) / 2 * 0.7),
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
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat();
  }

  @override
  void dispose() { _spin.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _spin,
      builder: (_, child) => Transform.rotate(
        angle: _spin.value * 2 * pi,
        child: child,
      ),
      child: Container(
        width: 60, height: 60,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            AppTheme.primary.withValues(alpha: 0.12),
            AppTheme.primaryLight.withValues(alpha: 0.05),
          ]),
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2), width: 2),
        ),
        child: const Center(child: Text('⚡', style: TextStyle(fontSize: 26))),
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
        vsync: this, duration: const Duration(milliseconds: 2400))
      ..repeat(reverse: true);
    _offset = Tween<double>(begin: -8.0, end: 8.0)
        .animate(CurvedAnimation(parent: _float, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _float.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _offset,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, _offset.value),
        child: child,
      ),
      child: Container(
        width: 96, height: 96,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            AppTheme.primary.withValues(alpha: 0.10),
            AppTheme.primaryLight.withValues(alpha: 0.04),
          ], begin: Alignment.topLeft, end: Alignment.bottomRight),
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.primary.withValues(alpha: 0.14), width: 2),
          boxShadow: [
            BoxShadow(color: AppTheme.primary.withValues(alpha: 0.12),
                blurRadius: 24, spreadRadius: 4)
          ],
        ),
        child: const Center(child: Text('🎮', style: TextStyle(fontSize: 42))),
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
        vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat(reverse: true);
    _scale = Tween<double>(begin: 0.85, end: 1.15)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: _scale,
    child: Text(widget.emoji, style: TextStyle(fontSize: widget.size)),
  );
}