import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guessinchat/widgets/arena_chat.dart';
import 'package:guessinchat/widgets/chat_crew.dart';
import 'package:guessinchat/widgets/chat_typing_pane.dart';
import 'package:guessinchat/widgets/galaxy_crew.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show ChannelResponse, RealtimeChannel, RealtimeClient;

const players = [
  {'id': 1, 'user_id': 'me', 'player_name': 'Nara'},
  {'id': 2, 'user_id': 'two', 'player_name': 'Arka'},
  {'id': 3, 'user_id': 'three', 'player_name': 'Citra'},
  {'id': 4, 'user_id': 'four', 'player_name': 'Bima'},
  {
    'id': 5,
    'user_id': 'five',
    'player_name': 'Pemain dengan nama panjang sekali',
  },
];

class _Wire extends RealtimeChannel {
  _Wire() : super('realtime:test', RealtimeClient('ws://localhost'));
  final history = <Map<String, dynamic>>[];
  _Wire? target;
  bool online = true;
  @override
  bool get canPush => online;
  @override
  Future<ChannelResponse> sendBroadcastMessage({
    required String event,
    required Map<String, dynamic> payload,
  }) async {
    history.add(payload);
    target?.trigger('broadcast', {'event': event, ...payload});
    return ChannelResponse.ok;
  }

  void signal(Object id, Object value) => trigger('broadcast', {
    'event': 'chat_typing',
    'payload': {'presence_id': id, 'typing': value, 'player_name': 'Palsu'},
  });
}

ChatCrew _join(_Wire wire, [String uid = 'me']) {
  final chat = ChatCrew(uid)
    ..bind(wire)
    ..updatePresence(players);
  addTearDown(chat.dispose);
  return chat;
}

void main() {
  testWidgets(
    'Two peers see the same room membership, never a draft or one signal per key',
    (tester) async {
      final receiver = _Wire();
      final sender = _Wire()..target = receiver;
      final me = _join(sender);
      final peer = _join(receiver, 'two');
      for (final text in ['p', 'pr', 'pri', 'private']) {
        me.typing(text);
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(sender.history, [
        {'presence_id': 1, 'typing': true},
      ]);
      expect(peer.typists.value, ['Nara']);
      expect(me.typists.value, isEmpty);
      await tester.pump(const Duration(milliseconds: 300));
      me.typing('private draft');
      expect(sender.history.length, 2);
      await tester.pump(const Duration(milliseconds: 1300));
      expect(peer.typists.value, ['Nara']);
      await tester.pump(const Duration(milliseconds: 100));
      expect(peer.typists.value, isEmpty);
      expect(sender.history.last, {'presence_id': 1, 'typing': false});
      me.typing('hi');
      me.typing('  ');
      expect(peer.typists.value, isEmpty);
      expect(sender.history.length, 5);
      sender.online = false;
      me.typing('offline');
      me.stopTyping();
      expect(sender.history.length, 5);
    },
  );

  testWidgets(
    'Independent timeouts, real messages and player departure remove only their own indicator',
    (tester) async {
      final wire = _Wire();
      final chat = _join(wire);
      chat.observe([]);
      wire.signal(1, true);
      wire.signal(99, true);
      wire.signal('2', true);
      wire.signal(2, 'true');
      expect(chat.typists.value, isEmpty);
      wire.signal(2, true);
      wire.signal(3, true);
      await tester.pump(const Duration(seconds: 2));
      wire.signal(3, true);
      wire.signal(4, true);
      expect(chat.typists.value, ['Arka', 'Citra', 'Bima']);
      await tester.pump(const Duration(milliseconds: 1100));
      expect(chat.typists.value, ['Citra', 'Bima']);
      chat.observe([
        {'id': 7, 'sender_id': 'four', 'text': 'halo'},
      ]);
      expect(chat.typists.value, ['Citra']);
      chat.updatePresence(players.where((p) => p['id'] != 3).toList());
      expect(chat.typists.value, isEmpty);
      wire.signal(3, true);
      expect(chat.typists.value, isEmpty);
      await tester.pump(const Duration(seconds: 4));
    },
  );

  testWidgets('Leave sends stop and late signals are ignored', (tester) async {
    final wire = _Wire();
    final chat = ChatCrew('me')
      ..bind(wire)
      ..updatePresence(players);
    wire.signal(2, true);
    chat.typing('abc');
    chat.dispose();
    wire.signal(4, true);
    await tester.pump(const Duration(seconds: 5));
    expect(wire.history.last['typing'], false);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'A classic avatar also announces typing and stops on blur and unmount',
    (tester) async {
      final wire = _Wire();
      final chat = _join(wire);
      final input = TextEditingController();
      addTearDown(input.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChatCrewScope(
              chat: chat,
              avatar: '😎',
              child: ChatInputBar(controller: input, onSend: () {}),
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'halo');
      expect(wire.history.last['typing'], true);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      expect(wire.history.last['typing'], false);
      await tester.enterText(find.byType(TextField), 'halo lagi');
      await tester.pumpWidget(const SizedBox.shrink());
      expect(wire.history.map((p) => p['typing']), [true, false, true, false]);
      expect(tester.takeException(), isNull);
    },
  );

  for (final width in [280.0, 320.0, 760.0]) {
    testWidgets('Chat indicator fits at $width and keeps the reader in place', (
      tester,
    ) async {
      final wire = _Wire();
      final chat = _join(wire);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(
                disableAnimations: true,
                textScaler: TextScaler.linear(1.4),
              ),
              child: ChatCrewScope(
                chat: chat,
                avatar: Crew.mika.id,
                child: SizedBox(
                  width: width,
                  height: width < 300 ? 120 : 350,
                  child: ChatTypingPane(
                    scroll: scroll,
                    avatarFor: (name) => name == 'Bima' ? '😎' : Crew.raka.id,
                    child: ListView(
                      controller: scroll,
                      children: const [SizedBox(height: 1200)],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      scroll.jumpTo(scroll.position.maxScrollExtent);
      wire.signal(2, true);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Arka sedang mengetik'), findsOneWidget);
      expect(scroll.position.extentAfter, 0);
      expect(
        tester.widget<PlayerPortrait>(find.byType(PlayerPortrait)).mood,
        CrewMood.typing,
      );
      wire.signal(3, true);
      await tester.pump();
      expect(find.text('Arka dan Citra'), findsOneWidget);
      wire.signal(4, true);
      wire.signal(5, true);
      await tester.pumpAndSettle();
      expect(find.text('Arka dan 3 lainnya'), findsOneWidget);
      expect(find.byType(PlayerPortrait), findsNWidgets(3));
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pump(const Duration(seconds: 4));
      expect(find.byType(PlayerPortrait), findsNothing);
      scroll.jumpTo(120);
      wire.signal(5, true);
      await tester.pumpAndSettle();
      expect(scroll.offset, 120);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 4));
    });
  }
}
