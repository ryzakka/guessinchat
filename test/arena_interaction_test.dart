import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guessinchat/models/chat_message.dart';
import 'package:guessinchat/screens/basic/basic_quiz_sheet.dart';
import 'package:guessinchat/screens/shared/quiz_constants.dart';
import 'package:guessinchat/widgets/arena_chat.dart';
import 'package:guessinchat/widgets/message_actions.dart';
import 'package:guessinchat/widgets/quiz_round_panel.dart';

void main() {
  testWidgets('Multiplayer shortcuts respect turn, clock, inventory and role', (
    tester,
  ) async {
    final answers = <String>[];
    Future<void> round({
      bool spectating = false,
      bool sending = false,
      bool answered = false,
      bool closed = false,
      int seconds = 12,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QuizRoundPanel(
              roundId: 1,
              question: 'Ibu kota Indonesia?',
              options: const [
                'D. Surabaya',
                'C. Jakarta',
                'B. Medan',
                'A. Makassar',
              ],
              correctKey: 'C',
              secondsLeft: seconds,
              hasAnswered: answered,
              closed: closed,
              spectator: spectating,
              submitting: sending,
              hiddenKeys: const {'B'},
              onAnswer: answers.add,
              selectedKey: answered ? 'C' : null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await round();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    expect(answers, isEmpty);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    expect(answers, ['C']);
    await round(sending: true);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
    await round(answered: true);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await round(seconds: 0);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    expect(
      tester.widget<InkWell>(find.byKey(const ValueKey('answer-C'))).onTap,
      isNull,
    );
    await round(closed: true);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await round(spectating: true);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    expect(answers, ['C']);
  });

  testWidgets(
    'Chat keeps reactions, player profile and messages accessible on a small screen',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      var profiles = 0, quizzes = 0, sends = 0;
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final msg = ChatMessage(
        id: '2',
        sender: 'Pemain dengan nama panjang',
        senderId: 'guest',
        createdAt: DateTime(2025),
        text: 'Siapa yang siap untuk ronde berikutnya?',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                Expanded(
                  child: ListView(
                    children: [
                      MessageActions(
                        message: msg,
                        playerName: 'Nara',
                        isMe: false,
                        dark: true,
                        child: MessageBubble(
                          msg: msg,
                          isMe: false,
                          avatarColor: Colors.teal,
                          initials: 'P',
                          onAvatarTap: () => profiles++,
                        ),
                      ),
                    ],
                  ),
                ),
                ChatInputBar(
                  controller: controller,
                  onQuizTap: () => quizzes++,
                  onSend: () => sends++,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byTooltip('Lihat atau beri reaksi').hitTestable(),
        findsOneWidget,
      );
      await tester.tap(find.bySemanticsLabel(RegExp('Profil Pemain')));
      await tester.tap(find.byTooltip('Buat kuis'));
      expect(profiles, 1);
      expect(quizzes, 1);
      await tester.tap(find.byTooltip('Kirim pesan'));
      expect(sends, 0);
      await tester.enterText(find.byType(TextField), 'Siap!');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Kirim pesan'));
      expect(sends, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Quiz request keeps its title, category and send action at small and large sizes',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      for (final size in [const Size(320, 568), const Size(900, 650)]) {
        tester.view.physicalSize = size;
        String? category;
        var sent = false;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: QuizSheet(
                title: 'Ajukan kuis',
                subtitle: 'Pilih tema dan kesulitan untuk diajukan ke host.',
                selectedCat: kCategories.first.$2,
                selectedDiff: 'sedang',
                onCatChanged: (key, label) => category = key,
                onDiffChanged: (_, _, _) {},
                btnLabel: 'Kirim ke host',
                btnColor: Colors.blue,
                onConfirm: () => sent = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Ajukan kuis').hitTestable(), findsOneWidget);
        expect(find.byIcon(Icons.science_rounded), findsOneWidget);
        await tester.tap(find.text('Sains'));
        expect(category, 'sains dan teknologi');
        await tester.tap(find.text('Kirim ke host'));
        expect(sent, isTrue);
        expect(tester.takeException(), isNull);
      }
    },
  );
}
