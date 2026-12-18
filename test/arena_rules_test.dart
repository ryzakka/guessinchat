import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guessinchat/models/room.dart';
import 'package:guessinchat/services/arena_rules.dart';
import 'package:guessinchat/widgets/quiz_round_panel.dart';
import 'package:guessinchat/widgets/game_feature_widgets.dart';

void main() {
  final people = <ArenaRow>[
    {'user_id': 'h', 'role': 'host'},
    {'user_id': 'p', 'role': 'player', 'status': 'answered'},
    {'user_id': 's', 'role': 'spectator'},
    {'user_id': 'gone', 'role': 'player', 'status': 'left'},
  ];
  test('Duel limits active participants and allows reconnects', () {
    final duel = Room.fromJson({'room_mode': 'duel'});
    expect(roomFull(duel, people, 'new'), isTrue);
    expect(roomFull(duel, people, 'p'), isFalse);
    expect(roomFull(Room.fromJson({'max_players': 3}), people, 'new'), isFalse);
    expect(roomFull(Room.fromJson({}), people, 'new'), isFalse);
    expect(Room.publicFields.split(','), isNot(contains('password')));
  });
  test(
    'Early close needs every active user, never a spectator or a namesake',
    () {
      expect(
        everyoneAnswered(people, [
          {'user_id': 'p'},
          {'user_id': 's'},
        ]),
        isFalse,
      );
      expect(
        everyoneAnswered(people, [
          {'user_id': 'p'},
          {'user_id': 'h'},
        ]),
        isTrue,
      );
      expect(everyoneAnswered([], []), isFalse);
    },
  );
  test('Clock uses server creation time even after a reconnect', () {
    final now = DateTime.utc(2026, 6, 1, 8, 0, 21);
    expect(remainingSeconds('2026-06-01T15:00:00+07:00', 30, now), 9);
    expect(remainingSeconds('2026-06-01T07:59:00Z', 30, now), 0);
    expect(remainingSeconds('2026-06-01T08:01:00Z', 30, now), 30);
  });
  test('Streak rounds up before applying double points', () {
    expect(
      [for (var i = 0; i < 6; i++) awardedPoints(3, i)],
      [0, 3, 5, 6, 9, 9],
    );
    expect(awardedPoints(3, 2, doubled: true), 10);
  });
  test(
    'A tournament ignores previous scores and keeps zero-point starters',
    () {
      final ranks = matchStandings(
        [
          {'user_id': 'h', 'player_name': 'Host', 'score': 102},
          {'user_id': 'p', 'player_name': 'Guest', 'score': 8},
          {'user_id': 's', 'player_name': 'Watching', 'score': 250},
        ],
        {
          'initial_scores': {'h': 100, 'p': 1, 's': 250},
          'players': {'h': 'Host', 'p': 'Guest', 'q': 'Other'},
        },
      );
      expect(ranks.map((e) => e['user_id']), ['p', 'h', 'q']);
      expect(ranks.map((e) => e['score']), [7, 2, 0]);
    },
  );
  testWidgets(
    'Spectators and pending submissions cannot answer or spend items',
    (tester) async {
      var hits = 0;
      Widget panel({
        bool spectator = false,
        bool sending = false,
        bool closed = false,
      }) => MaterialApp(
        home: Scaffold(
          body: QuizRoundPanel(
            roundId: 1,
            question: 'Ibukota?',
            options: const ['A. Beijing', 'B. London', 'C. Roma', 'D. Paris'],
            correctKey: 'D',
            secondsLeft: 15,
            closed: closed,
            hasAnswered: false,
            submitting: sending,
            spectator: spectator,
            hiddenKeys: const {'A', 'B'},
            onAnswer: (_) => hits++,
            tools: PowerupBar(
              amounts: const {'double_point': 1, 'time_freeze': 1},
              onUse: sending ? null : (_) => hits++,
            ),
          ),
        ),
      );
      await tester.pumpWidget(panel(spectator: true));
      expect(find.textContaining('Mode penonton'), findsOneWidget);
      expect(find.byType(ActionChip), findsNothing);
      final choice = find.byKey(const ValueKey('answer-D'));
      await tester.tap(choice);
      await tester.pumpWidget(panel(sending: true));
      await tester.tap(choice);
      expect(hits, 0);
      await tester.pumpWidget(panel());
      expect(find.byType(ActionChip), findsOneWidget);
      expect(find.byKey(const ValueKey('answer-A')), findsNothing);
      await tester.tap(choice);
      expect(hits, 1);
      await tester.pumpWidget(panel(closed: true));
      expect(find.byKey(const ValueKey('answer-A')), findsOneWidget);
      expect(find.byType(ActionChip), findsNothing);
      await tester.tap(choice);
      expect(hits, 1);
    },
  );
}
