import 'package:flutter/services.dart';
import '../theme/arcade_motion.dart';
import 'dart:math' as math;
import '../theme/arcade.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'game_art.dart';
import 'galaxy_crew.dart';
import 'round_players.dart';
import '../theme/war_diary_theme.dart';

List<String> quizOptionTexts(dynamic input) {
  final raw = input is String ? jsonDecode(input) : input;
  if (raw is Map) {
    return [
      'A',
      'B',
      'C',
      'D',
    ].where(raw.containsKey).map((key) => '$key. ${raw[key]}').toList();
  }
  return raw is List ? raw.map((value) => '$value').toList() : const [];
}

class QuizRoundPanel extends StatefulWidget {
  const QuizRoundPanel({
    super.key,
    required this.roundId,
    required this.question,
    required this.options,
    required this.correctKey,
    required this.secondsLeft,
    this.durationSeconds,
    required this.hasAnswered,
    required this.closed,
    required this.onAnswer,
    this.selectedKey,
    this.avatar,
    this.streak = 0,
    this.heading = 'Pertanyaan',
    this.details = '',
    this.dark = false,
    this.solo = false,
    this.accent = WD.ink,
    this.answers = const [],
    this.players = const [],
    this.extra,
    this.spectator = false,
    this.submitting = false,
    this.blocked = false,
    this.tools,
    this.hiddenKeys = const {},
  });
  final Object roundId;
  final String question, correctKey, heading, details;
  final List<String> options;
  final String? selectedKey, avatar;
  final int streak;
  final int secondsLeft;
  final int? durationSeconds;
  final bool hasAnswered, closed, dark, solo;
  final Color accent;
  final ValueChanged<String> onAnswer;
  final List answers;
  final List<RoundPlayer> players;
  final Widget? extra, tools;
  final bool spectator, submitting, blocked;
  final Set<String> hiddenKeys;
  @override
  State<QuizRoundPanel> createState() => _QuizRoundPanelState();
}

class _QuizRoundPanelState extends State<QuizRoundPanel> {
  final _scroll = ScrollController();
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant QuizRoundPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.roundId != widget.roundId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
      });
    }
  }

  bool get _canAnswer =>
      !widget.hasAnswered &&
      !widget.closed &&
      !widget.blocked &&
      !widget.spectator &&
      !widget.submitting &&
      widget.secondsLeft > 0;

  static final _optionPattern = RegExp(r'^([A-Z])[.\):\s]+(.*)$', dotAll: true);

  (String, String) _option(int index) {
    final raw = widget.options[index];
    final match = _optionPattern.firstMatch(raw);
    return (
      match?.group(1) ?? String.fromCharCode(65 + index),
      match?.group(2) ?? raw,
    );
  }

  static const _keys = {
    'A': LogicalKeyboardKey.keyA,
    'B': LogicalKeyboardKey.keyB,
    'C': LogicalKeyboardKey.keyC,
    'D': LogicalKeyboardKey.keyD,
  };

  @override
  Widget build(BuildContext context) {
    final body = _panel(context);
    if (widget.solo || widget.spectator) return body;
    final choices = [
      for (int i = 0; i < widget.options.length; i++) _option(i).$1,
    ];
    return CallbackShortcuts(
      bindings: {
        if (_canAnswer)
          for (final entry in _keys.entries)
            if (choices.contains(entry.key) &&
                !widget.hiddenKeys.contains(entry.key))
              SingleActivator(entry.value, includeRepeats: false): () =>
                  widget.onAnswer(entry.key),
      },
      child: Focus(autofocus: true, child: body),
    );
  }

  Widget _panel(BuildContext context) {
    return LayoutBuilder(
      builder: (context, bounds) {
        final compact = bounds.maxHeight < 485 || bounds.maxWidth < 335;
        final crew = widget.spectator ? null : Crew.find(widget.avatar ?? "");
        final tiny = bounds.maxHeight < 310;
        final reveal = widget.closed || widget.hasAnswered;
        final showPlayers = widget.players.isNotEmpty && !widget.solo;
        final progress = widget.spectator
            ? 'Mode penonton · ${widget.answers.length} jawaban masuk'
            : widget.submitting
            ? 'Mengirim jawaban…'
            : widget.secondsLeft <= 0
            ? 'Waktu habis. Menunggu host menutup ronde…'
            : widget.blocked
            ? 'Menyinkronkan dengan ruang…'
            : '${widget.answers.length} jawaban masuk';
        final reactions = RoundPlayers(
          key: ValueKey(widget.roundId),
          players: widget.players,
          progress: progress,
          compact: compact,
          reveal: reveal,
        );
        final reduced = MediaQuery.disableAnimationsOf(context);
        final urgent = widget.secondsLeft <= 5 && !widget.closed;
        final ink = widget.solo ? Arcade.ink : Colors.white;
        final accent = widget.solo ? WD.ink : Arcade.mint;
        final highlight = urgent ? WD.brickDark : Arcade.violet;
        final padding = tiny
            ? 6.0
            : compact
            ? 10.0
            : 16.0;
        return AnimatedContainer(
          duration: Duration(milliseconds: reduced ? 0 : 200),
          margin: EdgeInsets.all(widget.solo || tiny ? 0 : 7),
          decoration: !widget.solo
              ? Arcade.stage(
                  top: const Color(0xff3e3289),
                  bottom: Arcade.deep,
                  rim: urgent
                      ? Arcade.coral
                      : widget.dark
                      ? Arcade.gold
                      : const Color(0xff9b84ff),
                )
              : BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.white, Color(0xffeeecff)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: urgent
                        ? WD.brick
                        : widget.dark
                        ? widget.accent
                        : const Color(0xffc0baff),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: urgent
                          ? const Color(0x66fa3f68)
                          : const Color(0x3d130e41),
                      blurRadius: urgent ? 20 : 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  padding + 3,
                  tiny
                      ? 5
                      : compact
                      ? 9
                      : 14,
                  padding + 3,
                  tiny ? 5 : 10,
                ),
                child: Row(
                  children: [
                    if (crew != null && bounds.maxWidth >= 270) ...[
                      StarAura(
                        tint: urgent && !widget.hasAnswered
                            ? Arcade.coral
                            : Arcade.gold,
                        child: PlayerPortrait(
                          crew.id,
                          key: ValueKey(widget.roundId),
                          size: tiny
                              ? 32
                              : compact
                              ? 40
                              : widget.solo
                              ? 48
                              : 56,
                          mood: CrewMood.round(
                            seconds: widget.secondsLeft,
                            answered: widget.hasAnswered,
                            closed: widget.closed,
                            choice: widget.selectedKey,
                            correctKey: widget.correctKey,
                            streak: widget.streak,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ] else if (!widget.solo &&
                        bounds.maxWidth >= 330 &&
                        !tiny) ...[
                      Hovering(
                        distance: 2,
                        child: StarAura(
                          child: AnimatedSwitcher(
                            duration: Duration(milliseconds: reduced ? 0 : 240),
                            child: FoxArt(
                              widget.closed
                                  ? (widget.selectedKey == widget.correctKey
                                        ? FoxPose.cheering
                                        : FoxPose.greeting)
                                  : urgent
                                  ? FoxPose.panic
                                  : widget.hasAnswered
                                  ? FoxPose.happy
                                  : FoxPose.thinking,
                              key: ValueKey((
                                urgent,
                                widget.closed,
                                widget.hasAnswered,
                              )),
                              size: compact ? 44 : 56,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ] else if (bounds.maxWidth > 365 && !tiny) ...[
                      if (widget.solo && MediaQuery.sizeOf(context).width < 985)
                        AnimatedSwitcher(
                          duration: Duration(milliseconds: reduced ? 0 : 260),
                          child: Image.asset(
                            'assets/char/fox-${widget.closed ? (widget.selectedKey == widget.correctKey ? 'hore' : 'menyapa') : (urgent ? 'panik' : 'berpikir')}.webp',
                            key: ValueKey((urgent, widget.closed)),
                            width: 48,
                            height: 48,
                            excludeFromSemantics: true,
                          ),
                        )
                      else
                        Icon(
                          widget.dark
                              ? Icons.emoji_events_rounded
                              : Icons.bolt_rounded,
                          color: widget.dark && !urgent
                              ? const Color(0xffbc6800)
                              : highlight,
                          size: 30,
                        ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.heading,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Arcade.title(
                              compact ? 16 : 20,
                              widget.dark ? Arcade.gold : ink,
                            ),
                          ),
                          if (widget.details.isNotEmpty &&
                              !tiny &&
                              !(compact && widget.solo))
                            EmojiText(
                              widget.details,
                              maxLines: compact ? 1 : 2,
                              overflow: TextOverflow.ellipsis,
                              style: WD.typed(
                                size: 13,
                                color: widget.solo ? WD.textMuted : Arcade.ice,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Semantics(
                      container: true,
                      excludeSemantics: true,
                      label: widget.closed
                          ? 'Ronde selesai'
                          : 'Waktu tersisa ${widget.secondsLeft} detik',
                      child: TweenAnimationBuilder<double>(
                        key: ValueKey(urgent ? widget.secondsLeft : -1),
                        duration: Duration(milliseconds: reduced ? 0 : 380),
                        tween: Tween(
                          begin: urgent && !reduced ? 1.15 : 1,
                          end: 1,
                        ),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, child) =>
                            Transform.scale(scale: v, child: child),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? 8 : 12,
                            vertical: tiny ? 4 : 7,
                          ),
                          decoration: BoxDecoration(
                            color: urgent
                                ? WD.brickDark
                                : widget.solo
                                ? Arcade.plum
                                : Arcade.deep,
                            border: widget.solo
                                ? null
                                : Border.all(
                                    color: urgent ? Arcade.coral : Arcade.edge,
                                  ),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                widget.closed
                                    ? Icons.flag_rounded
                                    : Icons.timer_rounded,
                                size: 17,
                                color: urgent ? Colors.white : Arcade.gold,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                widget.closed
                                    ? 'Selesai'
                                    : '${widget.secondsLeft} dtk',
                                style: Arcade.title(compact ? 14 : 17),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.durationSeconds case final duration? when duration > 0)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: padding + 2),
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(widget.roundId),
                    tween: Tween(
                      end: widget.closed
                          ? 1
                          : (widget.secondsLeft / duration).clamp(0, 1),
                    ),
                    duration: Duration(milliseconds: reduced ? 0 : 460),
                    curve: Curves.easeOut,
                    builder: (_, value, _) => ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: ColoredBox(
                        color: widget.solo ? WD.paperDark : Arcade.deep,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: value,
                            child: Container(
                              height: tiny ? 5 : 9,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(6),
                                gradient: LinearGradient(
                                  colors:
                                      widget.closed &&
                                          widget.selectedKey ==
                                              widget.correctKey
                                      ? const [
                                          Color(0xff068956),
                                          Color(0xff35c688),
                                        ]
                                      : urgent ||
                                            (widget.closed &&
                                                widget.selectedKey != null)
                                      ? const [
                                          Color(0xffee295d),
                                          Color(0xffff9652),
                                        ]
                                      : const [
                                          Color(0xff6140e6),
                                          Color(0xff4a9eff),
                                          Color(0xff13cbb5),
                                        ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              else
                const DottedDivider(),
              if (showPlayers && reveal && !tiny)
                Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 4),
                  child: reactions,
                ),
              Expanded(
                child: ListView(
                  key: const ValueKey('quiz-content-scroll'),
                  controller: _scroll,
                  padding: EdgeInsets.fromLTRB(padding, padding, padding, 6),
                  children: [
                    if (showPlayers && (!reveal || tiny))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: reactions,
                      )
                    else if (!reveal && !widget.solo)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            progress,
                            textAlign: TextAlign.center,
                            style: WD.typed(size: 13, color: accent),
                          ),
                        ),
                      ),
                    if (!widget.closed &&
                        !widget.hasAnswered &&
                        !widget.spectator &&
                        widget.tools != null)
                      Padding(
                        padding: EdgeInsets.only(bottom: compact ? 6 : 12),
                        child: Center(child: widget.tools!),
                      ),
                    LayoutBuilder(
                      builder: (context, box) {
                        final scaled =
                            MediaQuery.textScalerOf(context).scale(16) / 16;
                        final grid =
                            box.maxWidth >=
                            (compact ? 388 : 490) * math.min(scaled, 1.6);
                        final reserved = showPlayers && !reveal ? 4.0 : 0.0;
                        final cardHeight = grid
                            ? (bounds.maxHeight * .207).clamp(44.0, 91.0)
                            : compact
                            ? (bounds.maxHeight * .118 - reserved).clamp(
                                46.0,
                                60.0,
                              )
                            : (bounds.maxHeight * .125 - reserved).clamp(
                                47.0,
                                76.0,
                              );
                        final width = grid
                            ? (box.maxWidth - 14) / 2
                            : box.maxWidth;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (grid && !compact)
                              SizedBox(
                                height: !widget.solo && bounds.maxHeight > 700
                                    ? 44
                                    : bounds.maxHeight > 470
                                    ? 22
                                    : 8,
                              ),
                            TweenAnimationBuilder<double>(
                              key: ValueKey(('question', widget.roundId)),
                              tween: Tween(begin: reduced ? 1 : 0, end: 1),
                              duration: const Duration(milliseconds: 280),
                              builder: (_, v, child) => Transform.translate(
                                offset: Offset(0, 9 * (1 - v)),
                                child: Opacity(
                                  opacity: .35 + .65 * v,
                                  child: child,
                                ),
                              ),
                              child: Text(
                                widget.question,
                                textAlign: TextAlign.center,
                                style: Arcade.title(
                                  grid && !compact
                                      ? 30
                                      : compact
                                      ? 18
                                      : 23,
                                  ink,
                                ).copyWith(height: 1.22),
                              ),
                            ),
                            SizedBox(
                              height: grid && !compact
                                  ? 28
                                  : compact
                                  ? 9
                                  : 20,
                            ),
                            Wrap(
                              spacing: 14,
                              children: [
                                for (int i = 0; i < widget.options.length; i++)
                                  SizedBox(
                                    width: width,
                                    child: _choice(
                                      context,
                                      i,
                                      grid,
                                      compact,
                                      cardHeight,
                                    ),
                                  ),
                              ],
                            ),
                            if (!widget.solo &&
                                _canAnswer &&
                                bounds.maxWidth >= 480 &&
                                bounds.maxHeight >= 620 &&
                                widget.options.length == 4)
                              Padding(
                                padding: const EdgeInsets.only(top: 26),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.keyboard_alt_outlined,
                                      color: Arcade.gold,
                                    ),
                                    const SizedBox(width: 9),
                                    Flexible(
                                      child: Text(
                                        'Klik jawaban atau tekan A, B, C, D',
                                        style: WD.typed(
                                          size: 14,
                                          color: Arcade.ice,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    if (!widget.solo &&
                        !widget.spectator &&
                        widget.closed &&
                        !widget.hasAnswered &&
                        widget.secondsLeft <= 0)
                      const Center(
                        child: GameArt(
                          GameAssets.timeout,
                          width: 130,
                          height: 60,
                          label: 'Waktu habis',
                        ),
                      ),
                    if (!widget.solo && (widget.hasAnswered || widget.closed))
                      Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 12),
                        child: Semantics(
                          liveRegion: true,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppIcon(
                                widget.closed
                                    ? Icons.fact_check_outlined
                                    : Icons.edit_note_rounded,
                                size: 20,
                                color: accent,
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  widget.closed
                                      ? widget.selectedKey == widget.correctKey
                                            ? 'Tepat sekali!'
                                            : 'Jawaban benar: ${widget.correctKey}'
                                      : 'Jawaban ${widget.selectedKey ?? ''} tersimpan. Tunggu pemain lain.',
                                  style: Arcade.title(17, ink),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (widget.extra != null) widget.extra!,
                    if (widget.closed && widget.answers.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Hasil pemain',
                        style: Arcade.title(18, Arcade.gold),
                      ),
                      const SizedBox(height: 10),
                      for (final answer in widget.answers)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              AppIcon(
                                answer['is_correct'] == true
                                    ? Icons.check_circle_outline_rounded
                                    : Icons.highlight_off_rounded,
                                size: 20,
                                color: answer['is_correct'] == true
                                    ? Arcade.mint
                                    : Arcade.coral,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '${answer['player_name'] ?? ''}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: WD.typed(size: 13, color: ink),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '${answer['chosen_key'] ?? '—'}',
                                style: WD.heading(
                                  size: 17,
                                  color: accent,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _choice(
    BuildContext context,
    int index,
    bool grid,
    bool compact,
    double cardHeight,
  ) {
    final (key, label) = _option(index);
    final chosen = widget.selectedKey == key;
    final correct = widget.closed && widget.correctKey == key;
    final wrong = widget.closed && chosen && !correct;
    if (!widget.closed && widget.hiddenKeys.contains(key)) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Container(
          alignment: Alignment.center,
          height: 50,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: WD.edge.withValues(alpha: 0.12),
          ),
          child: Text(
            '$key · Dieliminasi',
            style: WD.typed(size: 13, color: Arcade.ice),
          ),
        ),
      );
    }
    final enabled = _canAnswer;
    final dimmed = (widget.hasAnswered || widget.closed) && !chosen && !correct;

    const tones = [
      (Color(0xff8a5af6), Color(0xff6338d0)),
      (Color(0xff168cda), Color(0xff0962bb)),
      (Color(0xffed5481), Color(0xffc3265b)),
      (Color(0xff01a58a), Color(0xff007868)),
    ];
    final tone = tones[index % tones.length];
    final colors = correct
        ? const [Color(0xff0cae73), Color(0xff007952)]
        : wrong
        ? const [Color(0xffef5264), Color(0xffb81945)]
        : chosen
        ? const [Color(0xffffe189), Color(0xffffbd3f)]
        : dimmed
        ? const [Color(0xffeeecfa), Color(0xffdedbf1)]
        : [tone.$1, tone.$2];
    final fg = dimmed
        ? const Color(0xff595474)
        : chosen && !widget.closed
        ? Arcade.ink
        : Colors.white;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final badge = compact ? 29.0 : 36.0;
    return Padding(
      padding: EdgeInsets.only(bottom: compact ? 9 : 14),
      child: TweenAnimationBuilder<double>(
        key: ValueKey((widget.roundId, key, chosen, correct, wrong)),
        duration: Duration(milliseconds: reduced ? 0 : 310 + index * 45),
        tween: Tween(begin: reduced ? 1 : 0, end: 1),
        builder: (_, value, child) {
          final v = Curves.easeOutCubic.transform(value);
          return Transform.translate(
            offset: Offset(
              wrong ? math.sin(6 * math.pi * value) * (1 - value) * 9 : 0,
              chosen || correct ? 0 : (1 - v) * (6 + index * 4),
            ),
            child: Transform.scale(
              scale: chosen || correct
                  ? 1 + .036 * math.sin(value * math.pi)
                  : 1,
              child: child,
            ),
          );
        },
        child: ArcadePress(
          enabled: enabled,
          child: Semantics(
            button: true,
            excludeSemantics: true,
            onTap: enabled ? () => widget.onAnswer(key) : null,
            selected: chosen,
            enabled: enabled,
            label: 'Pilihan $key: $label${correct ? ', jawaban benar' : ''}',
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  if (!widget.solo && (correct || chosen || enabled))
                    BoxShadow(
                      color: colors.last.withValues(alpha: .32),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  BoxShadow(
                    offset: Offset(0, dimmed ? 2 : 4),
                    color: Color.lerp(
                      colors.last,
                      Arcade.night,
                      dimmed ? 0.14 : .37,
                    )!,
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: Ink(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: colors,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: widget.solo ? Colors.white30 : Colors.white38,
                      width: 1.5,
                    ),
                  ),
                  child: InkWell(
                    key: ValueKey('answer-$key'),
                    onTap: enabled ? () => widget.onAnswer(key) : null,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: cardHeight),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 9 : 13,
                          vertical: compact ? 6 : 10,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: badge,
                              height: badge,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(
                                  alpha: dimmed ? 0.5 : .96,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  key,
                                  style: Arcade.title(
                                    compact ? 17 : 20,
                                    chosen && !widget.closed
                                        ? Arcade.ink
                                        : colors.last == tone.$2
                                        ? tone.$2
                                        : dimmed
                                        ? WD.textMuted
                                        : colors.last,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: compact ? 9 : 13),
                            Expanded(
                              child: EmojiText(
                                label,
                                style: TextStyle(
                                  fontFamily: 'Barlow',
                                  fontWeight: FontWeight.w800,
                                  fontSize: compact
                                      ? 16
                                      : grid
                                      ? 21
                                      : 19,
                                  color: fg,
                                  height: 1.18,
                                ),
                              ),
                            ),
                            if (correct || chosen) ...[
                              const SizedBox(width: 5),
                              Icon(
                                correct
                                    ? Icons.check_circle_rounded
                                    : wrong
                                    ? Icons.cancel_rounded
                                    : Icons.lock_rounded,
                                color: fg,
                                size: compact ? 20 : 25,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
