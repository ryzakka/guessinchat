import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guessinchat/app_theme.dart';
import 'package:guessinchat/screens/auth/login_screen.dart';
import 'package:guessinchat/widgets/app_navigation_frame.dart';
import 'package:guessinchat/widgets/explore_room_filters.dart';
import 'package:guessinchat/widgets/lobby_design.dart';
import 'package:guessinchat/widgets/game_art.dart';
import 'package:guessinchat/widgets/quiz_round_panel.dart';

void setupView(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget app(Widget home) => MaterialApp(
  home: home,
  theme: AppTheme.createTheme(ThemeData.light().textTheme),
);
void main() {
  for (final size in [const Size(320, 568), const Size(1366, 768)]) {
    testWidgets('Lobby and navigation at $size', (tester) async {
      setupView(tester, size);
      final code = TextEditingController();
      final focus = FocusNode();
      addTearDown(code.dispose);
      addTearDown(focus.dispose);
      int selected = 0;
      bool joined = false;
      await tester.pumpWidget(
        app(
          AppNavigationFrame(
            selectedIndex: 0,
            onSelected: (i) => selected = i,
            child: LobbyScrollPage(
              slivers: [
                SliverToBoxAdapter(
                  child: LobbyPageHeader(title: 'Beranda', onProfile: () {}),
                ),
                SliverToBoxAdapter(
                  child: HomeLobbyHero(
                    onCreate: () {},
                    onExplore: () {},
                    joinCard: JoinByCodeCard(
                      controller: code,
                      focusNode: focus,
                      onJoin: () => joined = true,
                      onChanged: (_) {},
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: LobbyStats(rooms: 3)),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Peringkat'));
      expect(selected, 2);
      final join = find.byKey(const ValueKey('join-room-action'));
      await tester.ensureVisible(join);
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(join).onPressed, isNull);
      await tester.enterText(find.byType(TextField), 'ABC123');
      await tester.pumpAndSettle();
      await tester.tap(join);
      expect(joined, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Clearing search keeps the selected filter', (tester) async {
    final input = TextEditingController();
    addTearDown(input.dispose);
    String query = '';
    await tester.pumpWidget(
      app(
        Scaffold(
          body: ExploreRoomFilters(
            controller: input,
            onSearchChanged: (text) => query = text,
            selectedType: 'regular',
            onTypeChanged: (_) {},
            category: '',
            onCategory: () {},
            sortLabel: 'Baru',
            onSort: () {},
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Kuis');
    await tester.pump();
    expect(query, 'Kuis');
    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pump();
    expect(query, isEmpty);
    expect(input.text, isEmpty);
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Biasa'))
          .selected,
      isTrue,
    );
  });

  testWidgets(
    'Keyboard answer locks once and reveals a review after three rounds',
    (tester) async {
      setupView(tester, const Size(1366, 768));
      await tester.pumpWidget(app(const LoginScreen()));
      await tester.tap(find.text('Latihan solo · 3 soal'));
      await tester.pumpAndSettle();
      final finder = find.byType(QuizRoundPanel);
      for (int i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
        await tester.pumpAndSettle();
        expect(tester.widget<QuizRoundPanel>(finder).selectedKey, 'B');
        await tester.tap(find.text(i == 2 ? 'Lihat hasil' : 'Lanjut'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Ulasan jawaban'), findsOneWidget);
      expect(find.textContaining('Jawaban benar:'), findsNWidgets(3));
    },
  );

  testWidgets(
    'Medals advance to the next target or show a completed collection',
    (tester) async {
      for (final (count, label) in [
        (0, '0 / 1 permainan'),
        (10, '10 / 25 permainan'),
        (500, 'Semua medali terbuka! • 500 permainan'),
      ]) {
        await tester.pumpWidget(
          app(
            Scaffold(
              body: SingleChildScrollView(
                child: PlayMedalCollection(totalGames: count),
              ),
            ),
          ),
        );
        expect(find.text(label), findsOneWidget);
      }
    },
  );
}
