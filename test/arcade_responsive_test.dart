import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guessinchat/app_theme.dart';
import 'package:guessinchat/screens/auth/login_screen.dart';
import 'package:guessinchat/screens/basic/basic_chat_widgets.dart';
import 'package:guessinchat/theme/arcade_motion.dart';
import 'package:guessinchat/widgets/quiz_effects_overlay.dart';
import 'package:guessinchat/widgets/quiz_round_panel.dart';

void viewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

Widget game({
  bool reduced = false,
  Widget home = const LoginScreen(),
  double scale = 1,
}) => MaterialApp(
  theme: AppTheme.createTheme(ThemeData.light().textTheme),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      disableAnimations: reduced,
      textScaler: TextScaler.linear(scale),
    ),
    child: ArcadeMotion(child: child!),
  ),
  home: home,
);
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final fonts = FontLoader('Barlow');
    for (final weight in ['Regular', 'Bold', 'Black']) {
      fonts.addFont(rootBundle.load('assets/fonts/Barlow-$weight.ttf'));
    }
    await fonts.load();
  });
  testWidgets(
    'Motion control stops the sky and the help sheet scrolls in landscape',
    (tester) async {
      viewport(tester, const Size(667, 375));
      await tester.pumpWidget(game());
      final toggle = find.byTooltip('Kurangi animasi');
      await tester.ensureVisible(toggle);
      await tester.pump();
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Aktifkan animasi'), findsOneWidget);
      await tester.tap(find.text('Cara bermain'));
      await tester.pumpAndSettle();
      final close = find.text('Mengerti');
      await tester.ensureVisible(close);
      await tester.pumpAndSettle();
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(close, findsNothing);
    },
  );

  testWidgets('All four options are reachable after resizing a live round', (
    tester,
  ) async {
    viewport(tester, const Size(568, 320));
    await tester.pumpWidget(game(reduced: true));
    final start = find.text('Latihan solo · 3 soal');
    expect(start.hitTestable(), findsOneWidget);
    expect(find.text('Masuk dengan Google').hitTestable(), findsOneWidget);
    await tester.tap(start);
    await tester.pumpAndSettle();
    final panel = find.byType(QuizRoundPanel);
    final question = tester.widget<QuizRoundPanel>(panel).question;
    for (final size in const [
      Size(568, 320),
      Size(320, 568),
      Size(390, 844),
      Size(844, 390),
      Size(1366, 768),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(tester.widget<QuizRoundPanel>(panel).question, question);
      for (final letter in 'ABCD'.split('')) {
        final option = find.byKey(ValueKey('answer-$letter'));
        expect(option.hitTestable(), findsOneWidget, reason: '$size $letter');
      }
    }
    await tester.tap(find.byKey(const ValueKey('answer-D')));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(320, 568);
    await tester.pumpAndSettle();
    expect(tester.widget<QuizRoundPanel>(panel).selectedKey, 'D');
    expect(find.text('Lanjut').hitTestable(), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Long questions and scaled text scroll under a visible timer', (
    tester,
  ) async {
    viewport(tester, const Size(320, 568));
    String? choice;
    await tester.pumpWidget(
      game(
        scale: 1.45,
        reduced: true,
        home: Scaffold(
          body: QuizRoundPanel(
            roundId: 1,
            question:
                'Apa nama ibukota provinsi yang terletak di sebelah barat pulau Jawa?',
            options: const [
              'A. Kota dengan jawaban panjang di baris pertama',
              'B. Bandung',
              'C. Jakarta',
              'D. Serang',
            ],
            correctKey: 'D',
            secondsLeft: 4,
            hasAnswered: false,
            closed: false,
            onAnswer: (v) => choice = v,
          ),
        ),
      ),
    );
    final last = find.byKey(const ValueKey('answer-D'));
    await tester.ensureVisible(last);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Pilihan D: Serang'), findsOneWidget);
    expect(find.bySemanticsLabel('Waktu tersisa 4 detik'), findsOneWidget);
    await tester.tap(last);
    expect(choice, 'D');
    expect(find.text('4 dtk').hitTestable(), findsOneWidget);
  });

  testWidgets('Reduced effects show the multiplayer result and then clear it', (
    tester,
  ) async {
    viewport(tester, const Size(320, 568));
    await tester.pumpWidget(
      game(
        reduced: true,
        home: Scaffold(
          body: QuizEffectsOverlay(
            event: QuizEffectEvent(
              isCorrect: true,
              points: 25,
              streak: 3,
              diffKey: 'easy',
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Benar! +25 poin'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Benar! +25 poin'), findsNothing);
  });

  testWidgets('Long drafts leave space for chat in landscape and send once', (
    tester,
  ) async {
    viewport(tester, const Size(568, 320));
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    var sends = 0;
    await tester.pumpWidget(
      game(
        reduced: true,
        home: Scaffold(
          body: Column(
            children: [
              const Expanded(child: Center(child: Text('Obrolan'))),
              ChatInputBar(controller: controller, onSend: () => sends++),
            ],
          ),
        ),
      ),
    );
    final input = find.byType(TextField);
    await tester.enterText(input, List.filled(15, 'Teks panjang').join('\n'));
    await tester.pump();
    expect(tester.getSize(input).height, lessThan(105));
    expect(find.text('Obrolan').hitTestable(), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();
    expect(sends, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
