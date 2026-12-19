import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart' show RealtimeClient;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guessinchat/models/chat_message.dart';
import 'package:guessinchat/widgets/arena_chat.dart';
import 'package:guessinchat/widgets/chat_crew.dart';
import 'package:guessinchat/widgets/galaxy_crew.dart';
import 'package:guessinchat/widgets/message_actions.dart';

Map<String, dynamic> row(
  int id, {
  String from = 'me',
  String text = 'halo',
  bool bot = false,
}) => {'id': id, 'sender_id': from, 'text': text, 'is_bot': bot};

Map<String, dynamic> reaction(
  String emoji, {
  String from = 'other',
  int age = 0,
}) => {
  'user_id': from,
  'emoji': emoji,
  'created_at': DateTime.now()
      .subtract(Duration(seconds: age))
      .toUtc()
      .toIso8601String(),
};

void main() {
  testWidgets(
    'Room channel accepts both websocket and wrapped delivery without trusting the supplied emoji',
    (tester) async {
      final chat = ChatCrew(
        'me',
        readReaction: (id, rid) async => reaction(rid == 2 ? '😂' : '❤️'),
      );
      addTearDown(chat.dispose);
      final channel = chat.bind(
        RealtimeClient('ws://localhost').channel('demo'),
      );
      chat.observe([row(1)]);
      const event = {'type': 'broadcast', 'event': 'chat_reaction_added'};
      channel.trigger('broadcast', {
        ...event,
        'message_id': 1,
        'reaction_id': 2,
        'emoji': '🔥',
      });
      await tester.pump();
      expect(chat.local.value?.mood, CrewMood.laugh);
      channel.trigger('broadcast', {
        ...event,
        'payload': {'message_id': 1, 'reaction_id': 3},
      });
      await tester.pump();
      expect(chat.local.value?.mood, CrewMood.loved);
      await tester.pump(const Duration(seconds: 3));
      channel.trigger('broadcast', {
        ...event,
        'payload': {'message_id': '1', 'reaction_id': 4},
      });
      await tester.pump();
      expect(chat.local.value, isNull);
    },
  );

  test(
    'Laughter matches words and emoji without changing ordinary sentences',
    () {
      for (final text in [
        'Wkwkwk!',
        'Haha, kok bisa?',
        'hihihi',
        'LOL',
        'ngakak',
        'kocak🤣',
        '😂',
        'HEHE',
      ]) {
        expect(ChatCrew.messageMood(text), CrewMood.laugh, reason: text);
      }
      for (final text in [
        'bahasa',
        'halaman',
        'pengelolaan',
        'sehat',
        'waktu habis',
      ]) {
        expect(ChatCrew.messageMood(text), CrewMood.sent, reason: text);
      }
    },
  );

  testWidgets('Only new peer messages animate and the history stays still', (
    tester,
  ) async {
    final chat = ChatCrew('me');
    addTearDown(chat.dispose);
    final rows = [row(1, from: 'a'), row(2)];
    chat.observe(rows);
    expect(chat.peer.value, isNull);
    rows.add(row(3, from: 'a', text: 'wkwk'));
    chat.observe(rows);
    expect(chat.peer.value?.mood, CrewMood.laugh);
    expect(chat.peer.value?.messageId, 3);
    await tester.pump(const Duration(seconds: 3));
    chat.observe(rows);
    chat.observe([...rows, row(4), row(5, from: 'bot', bot: true)]);
    expect(chat.peer.value, isNull);
    chat.observe([row(6, from: 'b')]);
    expect(chat.peer.value?.mood, CrewMood.sent);
    await tester.pump(const Duration(seconds: 3));
    expect(chat.peer.value, isNull);
  });

  testWidgets(
    'Only verified recent reactions by another player on my messages count once',
    (tester) async {
      final reads = <int>[];
      final chat = ChatCrew(
        'me',
        readReaction: (id, rid) async {
          expect(id, 1);
          reads.add(rid);
          return switch (rid) {
            10 => reaction('❤️', from: 'me'),
            11 => reaction('🔥', age: 300),
            12 => reaction('hello'),
            13 => null,
            14 => reaction('😂'),
            _ => reaction('❤️'),
          };
        },
      );
      addTearDown(chat.dispose);
      chat.observe([row(1), row(2, from: 'other'), row(3, bot: true)]);
      for (final id in [2, 3, 999]) {
        await chat.receive(id, 10);
      }
      expect(reads, isEmpty);
      for (int rid = 10; rid <= 13; rid++) {
        await chat.receive(1, rid);
        expect(chat.local.value, isNull);
      }
      await chat.receive(1, 14);
      expect(chat.local.value?.mood, CrewMood.laugh);
      await tester.pump(const Duration(seconds: 1));
      await chat.receive(1, 15);
      await tester.pump(const Duration(seconds: 2));
      expect(chat.local.value?.mood, CrewMood.loved);
      expect(chat.local.value?.emoji, '❤️');
      await tester.pump(const Duration(seconds: 1));
      await chat.receive(1, 15);
      expect(chat.local.value, isNull);
      expect(reads, [10, 11, 12, 13, 14, 15]);
    },
  );

  testWidgets('An outstanding reaction cannot play after leaving a room', (
    tester,
  ) async {
    final request = Completer<Map<String, dynamic>?>();
    final chat = ChatCrew('me', readReaction: (_, _) => request.future);
    chat.observe([row(1)]);
    final pending = chat.receive(1, 42);
    chat.typing('x');
    chat.dispose();
    request.complete(reaction('😂'));
    await pending;
    await tester.pump(const Duration(seconds: 4));
    expect(tester.takeException(), isNull);
  });

  for (final reduced in [false, true]) {
    testWidgets(
      'Chat fits a small phone and updates the correct portrait (reduced: $reduced)',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 568);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final chat = ChatCrew(
          'me',
          readReaction: (_, _) async => reaction('❤️'),
        );
        final input = TextEditingController();
        addTearDown(input.dispose);
        addTearDown(chat.dispose);
        final mine = row(1);
        final peer = row(2, from: 'friend', text: 'wkwk!');
        chat.observe([mine]);
        Finder face(CrewMood mood) => find.byWidgetPredicate(
          (w) => w is PlayerPortrait && w.mood == mood,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: const Size(320, 568),
                disableAnimations: reduced,
              ),
              child: Scaffold(
                body: ChatCrewScope(
                  chat: chat,
                  avatar: Crew.mika.id,
                  child: Column(
                    children: [
                      for (final r in [mine, peer])
                        MessageActions(
                          message: ChatMessage.fromJson(r),
                          playerName: 'Nara',
                          isMe: r == mine,
                          child: MessageBubble(
                            msg: ChatMessage.fromJson(r),
                            isMe: r == mine,
                            avatarColor: Colors.blue,
                            initials: Crew.piko.id,
                          ),
                        ),
                      const Spacer(),
                      ChatInputBar(
                        controller: input,
                        onQuizTap: () {},
                        onSend: () {
                          chat.stopTyping();
                          input.clear();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        expect(face(CrewMood.idle), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'Halo!');
        await tester.pump();
        expect(face(CrewMood.typing), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 1500));
        expect(face(CrewMood.idle), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'Halo lagi!');
        await tester.tap(find.byTooltip('Kirim pesan'));
        await tester.pump();
        expect(face(CrewMood.sent), findsNothing);
        chat.sent('Halo lagi!');
        await tester.pump();
        expect(face(CrewMood.sent), findsOneWidget);
        chat.observe([mine, peer]);
        await tester.pump();
        expect(
          tester.widget<PlayerPortrait>(face(CrewMood.laugh)).id,
          Crew.piko.id,
        );
        chat.sent('😂');
        await tester.pump();
        expect(face(CrewMood.laugh), findsNWidgets(2));
        await chat.receive(1, 22);
        await tester.pump();
        expect(face(CrewMood.loved), findsOneWidget);
        expect(find.byIcon(Icons.favorite_rounded), findsNWidgets(2));
        await tester.pump(const Duration(seconds: 4));
        expect(face(CrewMood.idle), findsOneWidget);
        expect(find.byIcon(Icons.favorite_rounded), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
