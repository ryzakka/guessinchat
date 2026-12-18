import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guessinchat/screens/auth/login_screen.dart';
import 'package:guessinchat/widgets/quiz_round_panel.dart';

void main() {
  testWidgets(
    'Solo locks answers, times out, scores and restarts on a small screen',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      final start = find.text('Latihan solo · 3 soal');
      await tester.ensureVisible(start);
      await tester.tap(start);
      await tester.pumpAndSettle();
      for (int i = 0; i < 3; i++) {
        final panel = tester.widget<QuizRoundPanel>(
          find.byType(QuizRoundPanel),
        );
        if (i == 1) {
          await tester.pump(const Duration(seconds: 16));
          expect(find.text('Waktu habis'), findsOneWidget);
        } else {
          final choice = find.byKey(ValueKey('answer-${panel.correctKey}'));
          await tester.ensureVisible(choice);
          await tester.tap(choice);
          await tester.pumpAndSettle();
          expect(tester.widget<InkWell>(choice).onTap, isNull);
        }
        await tester.tap(find.text(i == 2 ? 'Lihat hasil' : 'Lanjut'));
        await tester.pumpAndSettle();
      }
      expect(find.text('2 dari 3 benar · 200 poin'), findsOneWidget);
      await tester.tap(find.text('Main lagi'));
      await tester.pumpAndSettle();
      expect(find.text('0 poin'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
