import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guessinchat/screens/basic/basic_chat_widgets.dart';
import 'package:guessinchat/screens/basic/basic_quiz_sheet.dart';
import 'package:guessinchat/widgets/responsive_pane_view.dart';

Widget arena({Object round = 1}) => MaterialApp(
  home: Scaffold(
    body: Column(
      children: [
        Expanded(
          child: ResponsivePaneView(
            primaryId: round,
            primaryLabel: 'Soal',
            primary: ListView(
              children: const [
                Text('Pertanyaan yang cukup panjang untuk layar ponsel kecil.'),
                Text('A. Jawaban pertama dengan penjelasan panjang'),
              ],
            ),
            secondary: ListView(children: const [Text('Pesan percakapan')]),
          ),
        ),
        const SizedBox(height: 64, child: TextField()),
      ],
    ),
  ),
);

void main() {
  const sizes = [
    Size(320, 568),
    Size(360, 640),
    Size(390, 844),
    Size(768, 1024),
    Size(1024, 768),
    Size(1366, 768),
    Size(844, 390),
  ];
  for (final size in sizes) {
    testWidgets('Arena fits ${size.width} x ${size.height}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(arena());
      await tester.pump();
      expect(tester.takeException(), isNull);
      if (size.width < 760) {
        await tester.tap(find.byKey(const ValueKey('secondary-pane-tab')));
        await tester.pump();
        expect(find.text('Pesan percakapan'), findsOneWidget);
        await tester.pumpWidget(arena(round: 2));
        await tester.pump();
        expect(
          find.textContaining('Pertanyaan yang cukup panjang'),
          findsOneWidget,
        );
      } else {
        expect(find.byKey(const ValueKey('wide-pane-layout')), findsOneWidget);
        expect(find.text('Pesan percakapan'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Keyboard leaves the composer above the inset', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(arena());
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pump();
    expect(find.text('Pesan percakapan'), findsOneWidget);
    expect(
      tester.getBottomRight(find.byType(TextField)).dy,
      lessThanOrEqualTo(360),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Quiz settings scroll in a short landscape viewport', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(844, 390);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QuizSheet(
            title: '🎯 Buat Soal',
            subtitle: 'Pilih kategori dan tingkat kesulitan',
            selectedCat: 'general',
            selectedDiff: 'mudah',
            onCatChanged: (_, __) {},
            onDiffChanged: (_, __, ___) {},
            btnLabel: 'Mulai Kuis',
            btnColor: Colors.teal,
            onConfirm: () {},
            questionCount: 5,
            onCountChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Mulai Kuis'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Chat controller remains usable after the input is removed', (
    tester,
  ) async {
    final controller = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: ChatInputBar(controller: controller, onSend: () {}),
          ),
        ),
      ),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    controller.text = 'Pesan setelah pindah tab';
    expect(tester.takeException(), isNull);
    controller.dispose();
  });
}
