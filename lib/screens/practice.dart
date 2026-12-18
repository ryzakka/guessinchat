import 'dart:async';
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
    if (locked) return;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WD.ink,
      appBar: AppBar(
        foregroundColor: Colors.white,
        backgroundColor: WD.ink,
        title: const Text(
          'Latihan solo',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '${hits * 100} poin',
                style: WD.heading(color: const Color(0xffffdd73), size: 20),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650, maxHeight: 780),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: done
                  ? results()
                  : Column(
                      children: [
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
                          ),
                        ),
                        if (locked)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Semantics(
                                    liveRegion: true,
                                    child: Text(
                                      answer == null
                                          ? 'Waktu habis'
                                          : answer == correct
                                          ? 'Benar! +100'
                                          : 'Jawaban $correct',
                                      style: WD.heading(color: Colors.white),
                                    ),
                                  ),
                                ),
                                FilledButton(
                                  onPressed: () => setState(() {
                                    index++;
                                    if (!done) startRound();
                                  }),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xffffdc66),
                                    foregroundColor: WD.ink,
                                    minimumSize: const Size(100, 48),
                                  ),
                                  child: Text(
                                    index == rounds - 1
                                        ? 'Lihat hasil'
                                        : 'Lanjut',
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget results() => SingleChildScrollView(
    child: Column(
      children: [
        Image.asset(
          'assets/char/fox-${hits == rounds ? "hore" : "senang"}.webp',
          height: 155,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (int i = 0; i < rounds; i++)
              Icon(
                i < hits ? Icons.star_rounded : Icons.star_outline_rounded,
                size: 46,
                color: const Color(0xffffdc66),
              ),
          ],
        ),
        Text(
          hits == rounds ? 'Sempurna!' : 'Latihan selesai',
          style: WD.heading(color: Colors.white, size: 34),
        ),
        Text(
          '$hits dari $rounds benar · ${hits * 100} poin',
          style: WD.heading(color: Colors.white, size: 21),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: WD.ink,
          ),
          onPressed: () => setState(() {
            index = 0;
            startRound();
          }),
          icon: const Icon(Icons.refresh),
          label: const Text('Main lagi'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Kembali', style: TextStyle(color: Colors.white)),
        ),
      ],
    ),
  );
}
