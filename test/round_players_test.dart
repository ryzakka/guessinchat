import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guessinchat/widgets/galaxy_crew.dart';
import 'package:guessinchat/widgets/quiz_round_panel.dart';
import 'package:guessinchat/widgets/round_players.dart';
import 'package:guessinchat/widgets/tournament_race_overlay.dart';

Map<String, RoundPlayer> results({
  bool answered = false,
  bool closed = false,
  bool synced = false,
  bool expired = false,
  int seconds = 12,
}) => RoundPlayer.resolve(
  sessionId: 42,
  roster: const [
    {'user_id': 'a', 'player_name': 'Ari', 'role': 'host'},
    {'user_id': 'b', 'player_name': 'Ari', 'role': 'player'},
    {'user_id': 'c', 'player_name': 'Citra', 'role': 'player'},
    {'user_id': 'd', 'player_name': 'Dina', 'role': 'spectator'},
    {'user_id': 'e', 'player_name': 'Eka', 'role': 'player', 'status': 'left'},
  ],
  answers: const [
    {'session_id': 42, 'user_id': 'a', 'is_correct': true},
    {'session_id': 42, 'user_id': 'b', 'is_correct': false},
    {'session_id': 41, 'user_id': 'c', 'is_correct': true},
    {'session_id': 42, 'user_id': 'd', 'is_correct': true},
  ],
  avatars: const {'a': '🐱', 'b': '🐲', 'c': '🐥'},
  secondsLeft: seconds,
  viewerAnswered: answered,
  closed: closed,
  finalAnswers: synced,
  expired: expired,
);

void main() {
  test(
    'Current participants are matched by id and both outcomes look locked',
    () {
      final peers = results();
      expect(peers.keys, ['a', 'b', 'c']);
      expect(peers['a']!.avatar, '🐱');
      expect(peers['b']!.avatar, '🐲');
      expect(peers['a']!.status, RoundStatus.locked);
      expect(peers['b']!.status, RoundStatus.locked);
      expect(peers['c']!.status, RoundStatus.thinking);
      expect(results(seconds: 4)['c']!.status, RoundStatus.hurry);
      for (final states in [results(answered: true), results(closed: true)]) {
        expect(states['a']!.status, RoundStatus.correct);
        expect(states['b']!.status, RoundStatus.wrong);
      }
    },
  );

  test(
    'Timeout requires expiration, closure and the final answer snapshot',
    () {
      expect(results(seconds: 0)['c']!.status, RoundStatus.pending);
      expect(
        results(closed: true, expired: true)['c']!.status,
        RoundStatus.pending,
      );
      expect(
        results(closed: true, synced: true)['c']!.status,
        RoundStatus.pending,
      );
      final end = results(closed: true, synced: true, expired: true);
      expect(end['c']!.status, RoundStatus.timeout);
      expect(end['b']!.status, RoundStatus.wrong);
    },
  );

  testWidgets(
    'Live portraits update on lock and close and reset on next question',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Future<void> show({
        int id = 1,
        bool answered = false,
        bool closed = false,
      }) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: QuizRoundPanel(
                roundId: id,
                question: 'Berapa dua tambah dua?',
                options: const ['2', '3', '4', '5'],
                correctKey: 'C',
                secondsLeft: closed ? 0 : 10,
                hasAnswered: answered,
                closed: closed,
                players: results(
                  answered: answered,
                  closed: closed,
                  synced: closed,
                  expired: closed,
                ).values.toList(),
                selectedKey: answered ? 'C' : null,
                onAnswer: (_) {},
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));
        expect(tester.takeException(), isNull);
      }

      Finder mood(CrewMood m) =>
          find.byWidgetPredicate((w) => w is PlayerPortrait && w.mood == m);
      for (final size in [
        const Size(320, 568),
        const Size(568, 280),
        const Size(1280, 740),
      ]) {
        tester.view.physicalSize = size;
        await show();
        expect(find.byIcon(Icons.lock_rounded), findsNWidgets(2));
        expect(mood(CrewMood.correct), findsNothing);
        await show(answered: true);
        expect(mood(CrewMood.correct), findsOneWidget);
        expect(mood(CrewMood.wrong), findsOneWidget);
        await show(closed: true);
        expect(mood(CrewMood.timeout), findsOneWidget);
        expect(find.bySemanticsLabel('Citra, Waktu habis'), findsOneWidget);
        await show(id: 2);
        expect(mood(CrewMood.timeout), findsNothing);
      }
    },
  );

  testWidgets(
    'Standings show late reactions for the right ids on small screens',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final ranking = [
        for (final id in 'bacdefgh'.split(''))
          RaceEntry(userId: id, name: 'Ari', score: 20, isMe: false),
      ];
      Future<void> race(Map<String, RoundPlayer> players) => tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 568),
              disableAnimations: true,
            ),
            child: Material(
              child: TournamentRaceOverlay(
                previousRanking: ranking,
                currentRanking: ranking,
                players: players,
                roundNumber: 3,
                totalRounds: 8,
                myName: 'Nara',
                onDismiss: () {},
              ),
            ),
          ),
        ),
      );
      await race({});
      await race(results(closed: true, expired: true, synced: true));
      final portraits = tester.widgetList<RoundPortrait>(
        find.byType(RoundPortrait),
      );
      expect(portraits.map((w) => w.player.status), [
        RoundStatus.wrong,
        RoundStatus.correct,
        RoundStatus.timeout,
      ]);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 6));
    },
  );
}
