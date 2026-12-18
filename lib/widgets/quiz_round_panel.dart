import '../theme/arcade.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'game_art.dart';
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
    this.heading = 'Pertanyaan',
    this.details = '',
    this.dark = false,
    this.solo = false,
    this.accent = WD.ink,
    this.answers = const [],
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
  final String? selectedKey;
  final int secondsLeft;
  final int? durationSeconds;
  final bool hasAnswered, closed, dark, solo;
  final Color accent;
  final ValueChanged<String> onAnswer;
  final List answers;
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

  @override
  Widget build(BuildContext context) {
    final urgent = widget.secondsLeft <= 5 && !widget.closed;
    final timerColor = urgent ? WD.brickDark : WD.ink;
    final compact = MediaQuery.sizeOf(context).height < 630;
    return Container(
      decoration: BoxDecoration(
        color: WD.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: WD.edge, width: 1.5),
      ),
      padding: const EdgeInsets.all(5),
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                14,
                compact ? 6 : 14,
                14,
                compact ? 6 : 12,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.heading,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Arcade.title(compact ? 16 : 19, Arcade.ink),
                        ),
                        if (widget.details.isNotEmpty &&
                            !(compact && widget.solo)) ...[
                          const SizedBox(height: 2),
                          Text(
                            widget.details,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: WD.typed(size: 13, color: WD.textMuted),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Semantics(
                    label: widget.closed
                        ? 'Ronde selesai'
                        : 'Waktu tersisa ${widget.secondsLeft} detik',
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: urgent ? const Color(0xFFFFE2EB) : WD.paperLight,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: urgent ? WD.brickDark : WD.edge,
                          width: urgent ? 2 : 1.2,
                        ),
                      ),
                      child: Text(
                        widget.closed ? 'Selesai' : '${widget.secondsLeft} dtk',
                        style: WD.heading(
                          size: 18,
                          color: timerColor,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (widget.durationSeconds case final duration? when duration > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(widget.roundId),
                  tween: Tween(
                    end: (widget.secondsLeft / duration).clamp(0.0, 1.0),
                  ),
                  duration: const Duration(milliseconds: 300),
                  builder: (_, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 7,
                    borderRadius: BorderRadius.circular(8),
                    color: urgent ? WD.brickDark : Arcade.violet,
                    backgroundColor: WD.paperDark,
                  ),
                ),
              )
            else
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: DottedDivider(),
              ),
            Expanded(
              child: ListView(
                key: const ValueKey('quiz-content-scroll'),
                controller: _scroll,
                padding: EdgeInsets.all(compact ? 8 : 16),
                children: [
                  if (!widget.closed && !widget.solo && !widget.hasAnswered)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          widget.spectator
                              ? 'Mode penonton · ${widget.answers.length} jawaban masuk'
                              : widget.submitting
                              ? 'Mengirim jawaban…'
                              : widget.secondsLeft <= 0
                              ? 'Waktu habis. Menunggu host menutup ronde…'
                              : widget.blocked
                              ? 'Menyinkronkan dengan ruang…'
                              : '${widget.answers.length} jawaban masuk',
                          style: WD.typed(size: 13, color: WD.ink),
                        ),
                      ),
                    ),
                  if (!widget.closed &&
                      !widget.hasAnswered &&
                      !widget.spectator &&
                      widget.tools != null)
                    widget.tools!,
                  LayoutBuilder(
                    builder: (context, box) {
                      final grid = box.maxWidth >= 540;
                      final width = grid
                          ? (box.maxWidth - 14) / 2
                          : box.maxWidth;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (grid && !compact) const SizedBox(height: 16),
                          Text(
                            widget.question,
                            textAlign: TextAlign.center,
                            style: Arcade.title(
                              grid && !compact
                                  ? 29
                                  : compact
                                  ? 18
                                  : 23,
                              Arcade.ink,
                            ).copyWith(height: 1.22),
                          ),
                          SizedBox(
                            height: grid && !compact
                                ? 28
                                : compact
                                ? 12
                                : 20,
                          ),
                          Wrap(
                            spacing: 14,
                            children: [
                              for (int i = 0; i < widget.options.length; i++)
                                SizedBox(
                                  width: width,
                                  child: _choice(context, i, grid),
                                ),
                            ],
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
                              color: WD.ink,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                widget.closed
                                    ? widget.selectedKey == widget.correctKey
                                          ? 'Tepat sekali!'
                                          : 'Jawaban benar: ${widget.correctKey}'
                                    : 'Jawaban ${widget.selectedKey ?? ''} tersimpan. Tunggu pemain lain.',
                                style: WD.hand(size: 20),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (widget.extra != null) widget.extra!,
                  if (widget.closed && widget.answers.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const SectionHeading('Hasil pemain'),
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
                                  ? WD.sageDark
                                  : WD.brickDark,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${answer['player_name'] ?? ''}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: WD.typed(size: 13),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '${answer['chosen_key'] ?? '—'}',
                              style: WD.heading(
                                size: 17,
                                color: WD.ink,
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
      ),
    );
  }

  Widget _choice(BuildContext context, int index, bool grid) {
    final raw = widget.options[index];
    final match = RegExp(
      r'^([A-Z])[.\):\s]+(.*)$',
      dotAll: true,
    ).firstMatch(raw);
    final key = match?.group(1) ?? String.fromCharCode(65 + index);
    final label = match?.group(2) ?? raw;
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
            style: WD.typed(size: 13, color: WD.ink),
          ),
        ),
      );
    }
    final enabled =
        !widget.hasAnswered &&
        !widget.closed &&
        !widget.blocked &&
        !widget.spectator &&
        !widget.submitting;
    final dimmed = (widget.hasAnswered || widget.closed) && !chosen && !correct;

    const tones = [
      Color(0xff5d40d6),
      Color(0xff076fa9),
      Color(0xffb13b6b),
      Color(0xff007763),
    ];
    final tone = tones[index % tones.length];
    final Color bg = correct
        ? const Color(0xFFCEF8EB)
        : wrong
        ? const Color(0xFFFFE2EB)
        : dimmed
        ? WD.paperDark.withValues(alpha: 0.55)
        : chosen
        ? const Color(0xffffebac)
        : Colors.white;
    final Color border = correct
        ? WD.sageDark
        : wrong
        ? WD.brickDark
        : chosen
        ? WD.ink
        : dimmed
        ? WD.edge.withValues(alpha: 0.6)
        : tone.withValues(alpha: .36);
    final Color chip = correct
        ? WD.sageDark
        : wrong
        ? WD.brickDark
        : dimmed
        ? WD.textMuted
        : WD.ink;
    final highlighted = correct || chosen;
    final keySize = MediaQuery.textScalerOf(
      context,
    ).scale(32).clamp(32.0, 56.0);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.sizeOf(context).height < 630 ? 6 : 10,
      ),
      child: Semantics(
        button: true,
        selected: chosen,
        enabled: enabled,
        label: 'Pilihan $key: $label${correct ? ', jawaban benar' : ''}',
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: border, width: highlighted ? 2 : 1.2),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('answer-$key'),
            onTap: enabled ? () => widget.onAnswer(key) : null,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: grid && MediaQuery.sizeOf(context).height >= 630
                    ? 82
                    : MediaQuery.sizeOf(context).height < 630
                    ? 49
                    : 62,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                child: Row(
                  children: [
                    Container(
                      width: keySize,
                      height: keySize,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: enabled ? tone : chip,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(key, style: Arcade.title(18)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: EmojiText(
                        label,
                        style: TextStyle(
                          fontFamily: "Barlow",
                          fontWeight: FontWeight.w700,
                          fontSize: grid ? 19 : 16,
                          color: dimmed ? WD.textMuted : WD.text,
                        ),
                      ),
                    ),
                    if (highlighted) ...[
                      const SizedBox(width: 10),
                      Icon(
                        correct
                            ? Icons.check_circle_outline_rounded
                            : wrong
                            ? Icons.highlight_off_rounded
                            : Icons.lock_outline_rounded,
                        color: chip,
                        size: 24,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
