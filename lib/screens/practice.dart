import '../theme/arcade_motion.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import '../theme/arcade.dart';
import 'package:flutter/material.dart';
import '../widgets/quiz_round_panel.dart';
import '../widgets/galaxy_crew.dart';
import '../theme/war_diary_theme.dart';

void openPractice(BuildContext context, {String? avatar}) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => _Practice(Crew.find(avatar ?? ''))),
  );
}

const _bank = [
  (
    'Planet mana yang dijuluki Planet Merah?',
    ['Mars', 'Venus', 'Saturnus', 'Merkurius'],
  ),
  ('Apa ibu kota Australia?', ['Canberra', 'Sydney', 'Melbourne', 'Perth']),
  (
    'Alat musik angklung biasanya dibuat dari apa?',
    ['Bambu', 'Logam', 'Kaca', 'Kulit'],
  ),
  ('Berapa hasil 8 × 7 − 6?', ['50', '42', '54', '62']),
  ('Hewan mana yang termasuk mamalia?', ['Paus', 'Hiu', 'Penyu', 'Gurita']),
  (
    'Selat apa yang memisahkan Jawa dan Sumatra?',
    ['Sunda', 'Malaka', 'Bali', 'Karimata'],
  ),
  ('Apa simbol kimia untuk emas?', ['Au', 'Ag', 'Fe', 'Cu']),
  (
    'Olahraga apa yang menggunakan kok?',
    ['Bulu tangkis', 'Tenis meja', 'Golf', 'Bisbol'],
  ),
  ('Berapa jumlah sisi segi delapan?', ['8', '6', '10', '12']),
];

class _Practice extends StatefulWidget {
  final Crew? crew;
  const _Practice(this.crew);
  @override
  State<_Practice> createState() => _PracticeState();
}

class _PracticeState extends State<_Practice> {
  static const rounds = 3, duration = 15;
  final List<String?> picks = [];
  final deck = _bank.toList();
  late List<String> options;
  late String correct;
  int index = 0, seconds = duration, hits = 0;
  String? answer;
  Timer? timer;
  bool get done => index == rounds;
  bool get locked => answer != null || seconds == 0;

  @override
  void initState() {
    super.initState();
    startRound();
  }

  void startRound() {
    if (index == 0) {
      picks.clear();
      deck.shuffle();
      hits = 0;
    }
    final choices = deck[index].$2;
    options = choices.toList()..shuffle();
    correct = 'ABCD'[options.indexOf(choices.first)];
    seconds = duration;
    answer = null;
    timer = Timer.periodic(const Duration(seconds: 1), (tick) {
      setState(() => seconds = (duration - tick.tick).clamp(0, duration));
      if (seconds == 0) tick.cancel();
    });
  }

  void choose(String key) {
    if (locked || done) return;
    timer?.cancel();
    HapticFeedback.selectionClick();
    setState(() {
      answer = key;
      if (key == correct) hits++;
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void next() {
    if (done || !locked) return;
    setState(() {
      picks.add(answer == null ? null : options['ABCD'.indexOf(answer!)]);
      index++;
      if (!done) startRound();
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final small = size.height < 480;
    return Scaffold(
      backgroundColor: Arcade.night,
      body: Sky(
        child: Stack(
          fit: StackFit.expand,
          children: [
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1140),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: size.width >= 680 ? 24 : 12,
                    ),
                    child: Column(
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: small ? 0 : 6,
                          ),
                          child: Row(
                            children: [
                              const BackButton(color: Colors.white),
                              Expanded(
                                child: Text(
                                  'Latihan solo',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Arcade.title(20),
                                ),
                              ),
                              if (!done &&
                                  size.width >= 660 &&
                                  size.height >= 420) ...[
                                steps(),
                                const Spacer(),
                              ],
                              TweenAnimationBuilder<double>(
                                key: ValueKey(hits),
                                duration: Duration(
                                  milliseconds:
                                      MediaQuery.disableAnimationsOf(context)
                                      ? 0
                                      : 480,
                                ),
                                tween: Tween(begin: hits == 0 ? 1 : 0, end: 1),
                                builder: (_, v, child) => Transform.scale(
                                  scale: 1 + .12 * (1 - (2 * v - 1).abs()),
                                  child: child,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: Arcade.panel(color: Arcade.plum),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.stars_rounded,
                                        color: Arcade.gold,
                                        size: 21,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '${hits * 100} poin',
                                        style: Arcade.title(17, Arcade.gold),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(child: done ? results() : roundView()),
                        SizedBox(height: small ? 6 : 12),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if ((!done && answer == correct) || (done && hits > 0))
              Positioned.fill(child: Celebration(key: ValueKey(index))),
          ],
        ),
      ),
    );
  }

  Widget steps() => Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (int i = 0; i < rounds; i++) ...[
        if (i > 0)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: 4,
            width: 34,
            color: i <= index ? Arcade.gold : Colors.white30,
          ),
        step(i),
      ],
    ],
  );

  Widget roundView() => CallbackShortcuts(
    bindings: {
      for (final (i, key) in [
        LogicalKeyboardKey.keyA,
        LogicalKeyboardKey.keyB,
        LogicalKeyboardKey.keyC,
        LogicalKeyboardKey.keyD,
      ].indexed)
        SingleActivator(key): () => choose('ABCD'[i]),
    },
    child: Focus(
      autofocus: true,
      child: LayoutBuilder(
        builder: (context, area) {
          final side = area.maxWidth >= 940 && area.maxHeight >= 480;
          final small = area.maxHeight < 535;
          final portrait = MediaQuery.sizeOf(context).width < 660;
          final reduced = MediaQuery.disableAnimationsOf(context);
          final right = answer == correct;
          final pose = locked
              ? (right ? 'hore' : 'menyapa')
              : (seconds <= 5 ? 'panik' : 'berpikir');
          final panel = QuizRoundPanel(
            avatar: side ? null : widget.crew?.id,
            roundId: index,
            question: deck[index].$1,
            options: options,
            correctKey: correct,
            secondsLeft: seconds,
            hasAnswered: answer != null,
            closed: locked,
            selectedKey: answer,
            onAnswer: choose,
            heading: 'Soal ${index + 1} dari $rounds',
            details: 'Benar +100 poin',
            durationSeconds: duration,
            solo: true,
          );
          final status = locked
              ? TweenAnimationBuilder<double>(
                  key: ValueKey(('feedback', index)),
                  tween: Tween(begin: reduced ? 1 : 0, end: 1),
                  duration: const Duration(milliseconds: 240),
                  builder: (_, v, child) => Transform.translate(
                    offset: Offset(0, 8 * (1 - v)),
                    child: child,
                  ),
                  child: feedback(),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      portrait
                          ? Icons.touch_app_rounded
                          : Icons.keyboard_alt_outlined,
                      color: Arcade.gold,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        portrait
                            ? 'Ketuk satu jawaban'
                            : 'Pilih jawaban atau tekan A, B, C, D',
                        style: WD.typed(size: 15, color: Colors.white),
                      ),
                    ),
                  ],
                );
          final body = ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: portrait ? 716 : 565,
              maxWidth: 780,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (portrait && area.maxHeight >= 600)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: steps(),
                  ),
                Expanded(child: panel),
                if (!small || locked)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: small ? 0 : 70,
                      maxHeight: area.maxHeight * .45,
                    ),
                    child: Center(
                      heightFactor: 1,
                      child: SingleChildScrollView(child: status),
                    ),
                  ),
              ],
            ),
          );
          return Center(
            child: side
                ? Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (widget.crew case final crew?)
                                StarAura(
                                  child: PlayerPortrait(
                                    crew.id,
                                    key: ValueKey(index),
                                    size: (area.maxWidth * .177).clamp(
                                      155,
                                      215,
                                    ),
                                    mood: CrewMood.round(
                                      seconds: seconds,
                                      answered: answer != null,
                                      closed: locked,
                                      choice: answer,
                                      correctKey: correct,
                                    ),
                                  ),
                                )
                              else
                                Hovering(
                                  child: FoxHero(
                                    height: (area.maxWidth * .177).clamp(
                                      155,
                                      215,
                                    ),
                                    pose: pose,
                                  ),
                                ),
                              const SizedBox(height: 26),
                              AnimatedSwitcher(
                                duration: Duration(
                                  milliseconds: reduced ? 0 : 200,
                                ),
                                child: Text(
                                  locked
                                      ? (right ? 'Hebat!' : 'Tetap semangat!')
                                      : seconds <= 5
                                      ? 'Ayo, pilih!'
                                      : 'Siap menjawab?',
                                  key: ValueKey(pose),
                                  textAlign: TextAlign.center,
                                  style: Arcade.title(26, Arcade.gold),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  for (int i = 0; i < rounds; i++)
                                    Icon(
                                      i < hits
                                          ? Icons.star_rounded
                                          : Icons.star_border_rounded,
                                      size: 38,
                                      color: i < hits
                                          ? Arcade.gold
                                          : Colors.white54,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 30),
                      Expanded(flex: 7, child: body),
                    ],
                  )
                : body,
          );
        },
      ),
    ),
  );

  Widget step(int i) {
    final passed = i < index || (i == index && locked);
    final right =
        passed &&
        (i == index ? answer == correct : picks[i] == deck[i].$2.first);
    return CircleAvatar(
      radius: 17,
      backgroundColor: passed
          ? (right ? Arcade.mint : WD.brick)
          : i == index
          ? Arcade.gold
          : Arcade.plum,
      child: passed
          ? Icon(
              right ? Icons.check_rounded : Icons.close_rounded,
              color: Arcade.ink,
            )
          : Text(
              '${i + 1}',
              style: Arcade.title(17, i == index ? Arcade.ink : Colors.white),
            ),
    );
  }

  Widget feedback() {
    final right = answer == correct;
    return Container(
      margin: const EdgeInsets.only(top: 7),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: Arcade.panel(color: Arcade.plum, radius: 16),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    answer == null
                        ? 'Waktu habis'
                        : right
                        ? 'Benar! +100'
                        : 'Belum tepat',
                    style: Arcade.title(
                      17,
                      right ? Arcade.mint : const Color(0xffff9aa8),
                    ),
                  ),
                  if (!right)
                    Text(
                      'Jawaban $correct · ${deck[index].$2.first}',
                      style: WD.typed(size: 14, color: Colors.white),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: next,
                style: FilledButton.styleFrom(
                  backgroundColor: Arcade.gold,
                  foregroundColor: Arcade.ink,
                  minimumSize: const Size(98, 48),
                ),
                child: Text(index == rounds - 1 ? 'Lihat hasil' : 'Lanjut'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget results() => SingleChildScrollView(
    child: Column(
      children: [
        if (widget.crew case final crew?)
          StarAura(
            child: PlayerPortrait(
              crew.id,
              size: MediaQuery.sizeOf(context).height < 660 ? 90 : 150,
              mood: hits == rounds ? CrewMood.streak : CrewMood.finish,
            ),
          )
        else
          Image.asset(
            'assets/char/fox-${hits == rounds ? "hore" : "senang"}.webp',
            height: MediaQuery.sizeOf(context).height < 660 ? 90 : 150,
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (int i = 0; i < rounds; i++)
              TweenAnimationBuilder<double>(
                tween: Tween(begin: .65, end: 1),
                duration: Duration(
                  milliseconds: MediaQuery.disableAnimationsOf(context)
                      ? 0
                      : 350 + 120 * i,
                ),
                curve: Curves.easeOutBack,
                builder: (_, value, child) =>
                    Transform.scale(scale: value, child: child),
                child: Icon(
                  i < hits ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: 44,
                  color: Arcade.gold,
                ),
              ),
          ],
        ),
        Text(
          hits == rounds ? 'Sempurna!' : 'Latihan selesai',
          style: Arcade.title(30),
        ),
        const SizedBox(height: 6),
        Text(
          '$hits dari $rounds benar · ${hits * 100} poin',
          style: WD.typed(color: Colors.white, size: 18),
        ),
        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            BrushButton(
              label: 'Main lagi',
              icon: Icons.refresh_rounded,
              onPressed: () => setState(() {
                index = 0;
                startRound();
              }),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(context),
              child: const Text('Kembali'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          constraints: const BoxConstraints(maxWidth: 530),
          decoration: Arcade.panel(),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Ulasan jawaban', style: Arcade.title(20, Arcade.ink)),
              for (final (i, pick) in picks.indexed) ...[
                const Divider(height: 26),
                Text('${i + 1}. ${deck[i].$1}', style: WD.typed(size: 16)),
                if (pick != deck[i].$2.first)
                  Text(
                    'Pilihanmu: ${pick ?? "Waktu habis"}',
                    style: WD.typed(color: WD.brickDark, size: 15),
                  ),
                Text(
                  'Jawaban benar: ${deck[i].$2.first}',
                  style: WD.typed(color: WD.sageDark, size: 15),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
    ),
  );
}
