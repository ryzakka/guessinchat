import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guessinchat/models/user_profile.dart';
import 'package:guessinchat/screens/practice.dart';
import 'package:guessinchat/screens/profile/edit_profile_screen.dart';
import 'package:guessinchat/screens/shared/tournament_controller.dart';
import 'package:guessinchat/widgets/galaxy_crew.dart';
import 'package:guessinchat/widgets/quiz_round_panel.dart';
import 'package:guessinchat/widgets/quiz_effects_overlay.dart';

void main() {
  Widget game(Widget body, {bool reduced = false}) => MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: child!,
    ),
    home: Scaffold(body: body),
  );

  Finder reaction(CrewMood mood) =>
      find.byWidgetPredicate((w) => w is PlayerPortrait && w.mood == mood);
  testWidgets('The clock, recorded choice and new rounds update the avatar', (
    tester,
  ) async {
    Future<void> round({
      int seconds = 12,
      String? choice,
      bool spectator = false,
      bool pending = false,
      int streak = 0,
      int id = 1,
    }) async {
      await tester.pumpWidget(
        game(
          QuizRoundPanel(
            avatar: '🐱',
            roundId: id,
            question: 'Berapa 2 + 2?',
            options: const ['3', '4', '5', '6'],
            correctKey: 'B',
            secondsLeft: seconds,
            selectedKey: choice,
            hasAnswered: choice != null && !pending,
            submitting: pending,
            closed: seconds == 0,
            spectator: spectator,
            streak: streak,
            onAnswer: (_) {},
          ),
        ),
      );
    }

    await round();
    expect(reaction(CrewMood.focus), findsOneWidget);
    await round(seconds: 5);
    expect(reaction(CrewMood.hurry), findsOneWidget);
    await round(choice: 'B', pending: true);
    expect(reaction(CrewMood.correct), findsNothing);
    await round(seconds: 0);
    expect(reaction(CrewMood.timeout), findsOneWidget);
    await round(seconds: 0, choice: 'B');
    expect(reaction(CrewMood.correct), findsOneWidget);
    await round(choice: 'B', streak: 3);
    expect(reaction(CrewMood.streak), findsOneWidget);
    await round(choice: 'A', streak: 4);
    expect(reaction(CrewMood.wrong), findsOneWidget);
    await round(id: 2);
    expect(reaction(CrewMood.focus), findsOneWidget);
    await round(spectator: true);
    expect(find.byType(PlayerPortrait), findsNothing);
  });
  testWidgets('Each character paints all poses and respects reduced motion', (
    tester,
  ) async {
    for (final mood in CrewMood.values) {
      await tester.pumpWidget(
        game(
          Wrap(
            children: [
              for (final c in Crew.values)
                PlayerPortrait(c.id, size: 88, mood: mood),
            ],
          ),
          reduced: true,
        ),
      );
      await tester.pump();
      expect(reaction(mood), findsNWidgets(8));
      expect(find.bySemanticsLabel('Piko, ${mood.label}'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'Effects display only the latest answer and keep the correct mood when motion is off',
    (tester) async {
      for (final ok in [true, false]) {
        await tester.pumpWidget(
          game(
            QuizEffectsOverlay(
              avatar: '🤖',
              event: QuizEffectEvent(
                isCorrect: ok,
                points: ok ? 2 : 0,
                streak: 3,
                diffKey: 'sedang',
              ),
            ),
            reduced: true,
          ),
        );
        await tester.pump();
        expect(reaction(ok ? CrewMood.streak : CrewMood.wrong), findsOneWidget);
      }
      await tester.pump(const Duration(seconds: 2));
      expect(find.byType(PlayerPortrait), findsNothing);
    },
  );

  testWidgets('A new round cancels the previous card and delayed streak', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      game(
        QuizEffectsOverlay(
          avatar: '🐲',
          event: QuizEffectEvent(
            isCorrect: true,
            points: 4,
            streak: 3,
            diffKey: 'sedang',
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(reaction(CrewMood.streak), findsOneWidget);
    await tester.pumpWidget(
      game(const QuizEffectsOverlay(avatar: '🐲', event: null)),
    );
    expect(find.byType(PlayerPortrait), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(PlayerPortrait), findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets(
    'Solo keeps the selected crew through resize, answers, timeout and results',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      tester.view.physicalSize = const Size(320, 568);
      await tester.pumpWidget(
        game(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => openPractice(context, avatar: Crew.zumi.id),
              child: const Text('Main'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Main'));
      await tester.pumpAndSettle();
      for (var round = 0; round < 3; round++) {
        expect(
          tester.widget<PlayerPortrait>(reaction(CrewMood.focus)).id,
          Crew.zumi.id,
        );
        final panel = tester.widget<QuizRoundPanel>(
          find.byType(QuizRoundPanel),
        );
        if (round == 1) {
          await tester.pump(const Duration(seconds: 15));
          expect(reaction(CrewMood.timeout), findsOneWidget);
        } else {
          final key = round == 0
              ? panel.correctKey
              : (panel.correctKey == 'A' ? 'B' : 'A');
          final option = find.byKey(ValueKey('answer-$key'));
          await tester.ensureVisible(option);
          await tester.tap(option);
          await tester.pumpAndSettle();
          expect(
            reaction(round == 0 ? CrewMood.correct : CrewMood.wrong),
            findsOneWidget,
          );
        }
        if (round == 0) {
          tester.view.physicalSize = const Size(1280, 800);
          await tester.pumpAndSettle();
          expect(reaction(CrewMood.correct), findsOneWidget);
        }
        await tester.tap(find.text(round == 2 ? 'Lihat hasil' : 'Lanjut'));
        await tester.pumpAndSettle();
      }
      expect(reaction(CrewMood.finish), findsOneWidget);
    },
  );

  testWidgets(
    'Tapping the studio preview is temporary and never edits profile data',
    (tester) async {
      await tester.pumpWidget(
        game(
          EditProfileScreen(
            profile: UserProfile.fromJson({
              'id': 'demo',
              'display_name': 'Arka',
              'avatar_emoji': '🐲',
            }),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final mood in [
        CrewMood.correct,
        CrewMood.wrong,
        CrewMood.hurry,
        CrewMood.timeout,
        CrewMood.streak,
        CrewMood.winner,
      ]) {
        await tester.tap(find.byTooltip('Coba ekspresi'));
        await tester.pump();
        expect(reaction(mood), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.pump(const Duration(seconds: 2));
      expect(reaction(CrewMood.idle), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('save-profile')))
            .onPressed,
        isNull,
      );
    },
  );
  for (final reduced in [true, false]) {
    testWidgets('The top scorer celebrates on the podium (reduced: $reduced)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        game(
          const TournamentPodiumScreen(
            scores: [
              // The event can arrive unsorted with an outdated local avatar.
              {'user_id': 'me', 'player_name': 'Arka', 'score': 8},
              {
                'user_id': 'winner',
                'player_name': 'Arka',
                'score': 10,
                'avatar_emoji': '🐱',
              },
              {'player_name': 'Laras', 'score': 6},
            ],
            avatars: {'Arka': '🐲', 'Laras': '🐹'},
            myUserId: 'me',
            myName: 'Arka',
            totalRounds: 6,
            roomName: 'Komet',
          ),
          reduced: reduced,
        ),
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      final winner = tester.widget<PlayerPortrait>(reaction(CrewMood.winner));
      expect(winner.id, '🐱');
      expect(find.text('Peringkat #2'), findsOneWidget);
      expect(reaction(CrewMood.correct), findsWidgets);
      expect(tester.takeException(), isNull);
      if (reduced) expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  }
}
