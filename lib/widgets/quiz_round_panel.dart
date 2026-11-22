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
    required this.hasAnswered,
    required this.closed,
    required this.onAnswer,
    this.selectedKey,
    this.heading = 'Pertanyaan',
    this.details = '',
    this.dark = false, // dipertahankan untuk kompatibilitas; tema War Diary selalu kertas
    this.accent = WD.ink,
    this.answers = const [],
    this.extra,
  });
  final Object roundId;
  final String question, correctKey, heading, details;
  final List<String> options;
  final String? selectedKey;
  final int secondsLeft;
  final bool hasAnswered, closed, dark;
  final Color accent;
  final ValueChanged<String> onAnswer;
  final List<Map<String, dynamic>> answers;
  final Widget? extra;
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
    // Bingkai kertas ganda, sama seperti PaperPanel
    return Container(
      decoration: BoxDecoration(
        color: WD.paper,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: WD.edge, width: 1.5),
      ),
      padding: const EdgeInsets.all(5),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: WD.edge.withValues(alpha: 0.55)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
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
                          style: WD.heading(size: 22),
                        ),
                        if (widget.details.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            widget.details,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: WD.typed(size: 11, color: WD.textMuted),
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
                        color: urgent
                            ? const Color(0xFFF2DDD6)
                            : WD.paperLight,
                        borderRadius: BorderRadius.circular(3),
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
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: DottedDivider(),
            ),
            Expanded(
              child: ListView(
                key: const ValueKey('quiz-content-scroll'),
                controller: _scroll,
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    widget.question,
                    style: WD.typed(size: 17, color: WD.text)
                        .copyWith(height: 1.5),
                  ),
                  const SizedBox(height: 20),
                  for (int index = 0; index < widget.options.length; index++)
                    _choice(context, index),
                  if (widget.closed &&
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
                  if (widget.hasAnswered || widget.closed)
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
                                    ? 'Kunci jawaban: ${widget.correctKey}'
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

  Widget _choice(BuildContext context, int index) {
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
    final enabled = !widget.hasAnswered && !widget.closed;
    final dimmed = !enabled && !chosen && !correct;

    final Color bg = correct
        ? const Color(0xFFDCE6C8)
        : wrong
        ? const Color(0xFFF2DDD6)
        : dimmed
        ? WD.paperDark.withValues(alpha: 0.55)
        : WD.paperLight;
    final Color border = correct
        ? WD.sageDark
        : wrong
        ? WD.brickDark
        : chosen
        ? WD.ink
        : dimmed
        ? WD.edge.withValues(alpha: 0.6)
        : WD.edge;
    final Color chip = correct
        ? WD.sageDark
        : wrong
        ? WD.brickDark
        : dimmed
        ? WD.textMuted
        : WD.ink;
    final highlighted = correct || chosen;
    final keySize = MediaQuery.textScalerOf(context).scale(30).clamp(30.0, 56.0);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        selected: chosen,
        enabled: enabled,
        label: 'Pilihan $key: $label${correct ? ', jawaban benar' : ''}',
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(3),
            side: BorderSide(color: border, width: highlighted ? 2 : 1.2),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('answer-$key'),
            onTap: enabled ? () => widget.onAnswer(key) : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                child: Row(
                  children: [
                    Container(
                      width: keySize,
                      height: keySize,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: chip, width: 2),
                      ),
                      child: Text(
                        key,
                        style: WD.heading(
                          size: 16,
                          color: chip,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: EmojiText(
                        label,
                        style: WD.typed(
                          size: 14,
                          color: dimmed ? WD.textMuted : WD.text,
                        ),
                      ),
                    ),
                    if (highlighted) ...[
                      const SizedBox(width: 10),
                      AppIcon(
                        correct
                            ? Icons.check_circle_outline_rounded
                            : wrong
                            ? Icons.highlight_off_rounded
                            : Icons.edit_outlined,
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