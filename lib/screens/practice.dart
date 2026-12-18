import 'dart:async';
import 'package:flutter/services.dart';
import '../theme/arcade.dart';
import 'package:flutter/material.dart';
import '../widgets/quiz_round_panel.dart';
import '../theme/war_diary_theme.dart';

void openPractice(BuildContext context) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => const _Practice()),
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
  const _Practice();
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
    final wide = MediaQuery.sizeOf(context).width >= 680;
    return Scaffold(
      backgroundColor: Arcade.night,
      body: Sky(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: wide ? 24 : 12),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          const BackButton(color: Colors.white),
                          Expanded(
                            child: Text(
                              'Latihan solo',
                              style: Arcade.title(20),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: Arcade.panel(color: Arcade.plum),
                            child: Row(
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
                        ],
                      ),
                    ),
                    Expanded(child: done ? results() : roundView(wide)),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget roundView(bool wide) => CallbackShortcuts(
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
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: wide ? 510 : 620),
          child: Column(
            children: [
              if (MediaQuery.sizeOf(context).height > 630)
                Padding(
                  padding: const EdgeInsets.only(bottom: 15),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (int i = 0; i < rounds; i++) ...[
                        if (i > 0)
                          Container(
                            height: 3,
                            width: 38,
                            color: i <= index ? Arcade.gold : Colors.white30,
                          ),
                        step(i),
                      ],
                    ],
                  ),
                ),
              Expanded(
                child: QuizRoundPanel(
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
                ),
              ),
              if (locked)
                feedback()
              else if (wide && MediaQuery.sizeOf(context).height >= 540)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Pilih jawaban atau tekan A, B, C, D',
                    style: WD.typed(size: 15, color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget step(int i) {
    final passed = i < index;
    final right = passed && picks[i] == deck[i].$2.first;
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
      margin: const EdgeInsets.only(top: 8),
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
                    style: Arcade.title(17, right ? Arcade.mint : WD.brick),
                  ),
                  if (!right)
                    Text(
                      'Jawaban $correct',
                      style: WD.typed(size: 14, color: Colors.white),
                    ),
                ],
              ),
            ),
          ),
          FilledButton(
            onPressed: next,
            style: FilledButton.styleFrom(
              backgroundColor: Arcade.gold,
              foregroundColor: Arcade.ink,
              minimumSize: const Size(98, 48),
            ),
            child: Text(index == rounds - 1 ? 'Lihat hasil' : 'Lanjut'),
          ),
        ],
      ),
    );
  }

  Widget results() => SingleChildScrollView(
    child: Column(
      children: [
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
                duration: Duration(milliseconds: 350 + 120 * i),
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
