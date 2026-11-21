import 'dart:convert';
import 'package:flutter/material.dart';
import 'game_art.dart';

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
    this.dark = false,
    this.accent = const Color(0xFF147D78),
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
    if (oldWidget.roundId != widget.roundId)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
      });
  }

  @override
  Widget build(BuildContext context) {
    final ink = widget.dark ? Colors.white : const Color(0xFF16343A);
    final muted = widget.dark ? Colors.white60 : const Color(0xFF63777C);
    final line = widget.dark ? Colors.white12 : const Color(0xFFE1E9E9);
    final base = widget.dark ? const Color(0xFF15292E) : Colors.white;
    final accent = widget.accent;
    return Material(
      color: base,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: line),
      ),
      child: ArtPanel(
        asset: widget.dark ? GameAssets.darkWeave : GameAssets.paper,
        opacity: widget.dark ? 0.20 : 0.06,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(18),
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
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                        if (widget.details.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            widget.details,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              height: 1.4,
                              color: muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  FoxArt(
                    widget.closed
                        ? FoxPose.cheering
                        : widget.hasAnswered
                        ? FoxPose.happy
                        : widget.secondsLeft <= 5
                        ? FoxPose.focused
                        : FoxPose.thinking,
                    size: 34,
                  ),
                  const SizedBox(width: 12),
                  Semantics(
                    label: widget.closed
                        ? 'Ronde selesai'
                        : 'Waktu tersisa ${widget.secondsLeft} detik',
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (widget.secondsLeft <= 5 && !widget.closed
                                    ? const Color(0xFFD34154)
                                    : accent)
                                .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        widget.closed ? 'Selesai' : '${widget.secondsLeft} dtk',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: widget.secondsLeft <= 5 && !widget.closed
                              ? const Color(0xFFD34154)
                              : accent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: line),
            Expanded(
              child: ListView(
                key: const ValueKey('quiz-content-scroll'),
                controller: _scroll,
                padding: const EdgeInsets.all(18),
                children: [
                  Text(
                    widget.question,
                    style: TextStyle(
                      fontSize: 20,
                      height: 1.45,
                      fontWeight: FontWeight.w700,
                      color: ink,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 22),
                  for (int index = 0; index < widget.options.length; index++)
                    _choice(context, index, ink, muted, line),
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
                            Icon(
                              widget.closed
                                  ? Icons.fact_check_outlined
                                  : Icons.check_circle_outline_rounded,
                              size: 19,
                              color: accent,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                widget.closed
                                    ? 'Kunci jawaban: ${widget.correctKey}'
                                    : 'Jawaban ${widget.selectedKey ?? ''} tersimpan. Tunggu pemain lain.',
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.5,
                                  color: muted,
                                ),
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
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final answer in widget.answers)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Row(
                          children: [
                            Icon(
                              answer['is_correct'] == true
                                  ? Icons.check_circle_outline_rounded
                                  : Icons.cancel_outlined,
                              size: 20,
                              color: answer['is_correct'] == true
                                  ? const Color(0xFF229967)
                                  : const Color(0xFFD34154),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${answer['player_name'] ?? ''}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 13, color: ink),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '${answer['chosen_key'] ?? '—'}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: muted,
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

  Widget _choice(
    BuildContext context,
    int index,
    Color ink,
    Color muted,
    Color line,
  ) {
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
    final selectedColor = correct
        ? const Color(0xFF229967)
        : wrong
        ? const Color(0xFFD34154)
        : widget.accent;
    final highlighted = correct || chosen;
    final enabled = !widget.hasAnswered && !widget.closed;
    final keySize = MediaQuery.textScalerOf(
      context,
    ).scale(30).clamp(38.0, 64.0);
    final badgeSize = MediaQuery.textScalerOf(
      context,
    ).scale(16).clamp(22.0, 34.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        selected: chosen,
        enabled: enabled,
        label: 'Pilihan $key: $label${correct ? ', jawaban benar' : ''}',
        child: Material(
          color: highlighted
              ? selectedColor.withValues(alpha: widget.dark ? 0.18 : 0.07)
              : widget.dark
              ? Colors.white.withValues(alpha: 0.03)
              : const Color(0xFFFAFCFB),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: highlighted ? selectedColor : line,
              width: highlighted ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('answer-$key'),
            onTap: enabled ? () => widget.onAnswer(key) : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.all(13),
                child: Row(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        GameArt(
                          GameAssets.answerOrbs[index % 4],
                          width: keySize,
                          height: keySize,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            width: badgeSize,
                            height: badgeSize,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: widget.dark
                                  ? const Color(0xFF15292E)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: line),
                            ),
                            child: Text(
                              key,
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.1,
                                fontWeight: FontWeight.w700,
                                color: highlighted ? selectedColor : muted,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.45,
                          color: ink,
                          fontWeight: chosen || correct
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    if (highlighted) ...[
                      const SizedBox(width: 10),
                      Icon(
                        correct
                            ? Icons.check_circle_rounded
                            : wrong
                            ? Icons.cancel_rounded
                            : Icons.radio_button_checked_rounded,
                        color: selectedColor,
                        size: 21,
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
