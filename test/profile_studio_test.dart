import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guessinchat/models/user_profile.dart';
import 'package:guessinchat/screens/profile/edit_profile_screen.dart';
import 'package:guessinchat/widgets/galaxy_crew.dart';

void main() {
  final profile = UserProfile.fromJson({
    'id': 'local',
    'display_name': 'Nara',
    'avatar_emoji': '🦊',
    'avatar_color': '#6750A4',
    'avatar_frame': 'aurora',
    'badge_id': 'stardust',
    'tagline': 'Satu ronde lagi!',
  });

  Future<void> open(WidgetTester tester, Size size, {double scale = 1}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (ctx, child) => MediaQuery(
          data: MediaQuery.of(ctx).copyWith(
            textScaler: TextScaler.linear(scale),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: EditProfileScreen(profile: profile),
      ),
    );
    await tester.pumpAndSettle();
  }

  final save = find.byKey(const ValueKey('save-profile'));
  bool canSave(WidgetTester tester) =>
      tester.widget<FilledButton>(save).onPressed != null;
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  test('Crew identifiers round-trip through a single profile emoji', () {
    expect(Crew.values.map((c) => c.id).toSet(), hasLength(8));
    for (final member in Crew.values) {
      expect(member.id.runes, hasLength(1));
      expect(
        Crew.find(
          UserProfile.fromJson({'avatar_emoji': member.id}).avatarEmoji,
        ),
        member,
      );
    }
    expect(Crew.find(profile.avatarEmoji), isNull);
    expect(profileFrame('unknown').id, 'none');
  });
  for (final size in [
    const Size(320, 568),
    const Size(667, 320),
    const Size(1440, 900),
  ]) {
    testWidgets('Studio tabs, picker and reset at $size', (tester) async {
      await open(tester, size, scale: size.width == 320 ? 1.3 : 1);
      expect(canSave(tester), isFalse);
      await tap(tester, find.text('Piko'));
      expect(canSave(tester), isTrue);
      if (size.height > 500) {
        expect(find.text('PIKO · ROBOT ORBIT'), findsOneWidget);
      }
      await tap(tester, find.text('Laguna'));
      if (size.height > 500) {
        final preview = tester.widget<ProfileFramedAvatar>(
          find.byType(ProfileFramedAvatar).first,
        );
        expect(preview.frame.id, 'ocean');
        expect(preview.emoji, '🤖');
        expect(preview.color, profileColor('#06B6D4'));
      }
      await tap(tester, find.text('Bingkai'));
      await tap(tester, find.text('Galaksi'));
      await tap(tester, find.text('Warna'));
      await tap(tester, find.bySemanticsLabel('Warna #E11D48'));
      await tap(tester, find.text('Julukan'));
      await tap(tester, find.text('Si Jenius'));
      await tap(tester, find.text('Nama'));
      await tester.enterText(
        find.byKey(const ValueKey('profile-name-input')),
        'Gala',
      );
      await tester.pumpAndSettle();
      if (size.height > 500) expect(find.text('Gala'), findsNWidgets(2));
      await tap(tester, find.byTooltip('Kembalikan profil awal'));
      expect(canSave(tester), isFalse);
      expect(find.text('Nara'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'Shuffle keeps identity, back can cancel, classic emoji still selectable',
    (tester) async {
      await open(tester, const Size(390, 844));
      await tap(tester, find.byTooltip('Acak tampilan'));
      expect(find.text('Nara'), findsOneWidget);
      expect(find.text(profile.tagline), findsOneWidget);
      expect(find.text('Debu Bintang'), findsOneWidget);
      await tap(tester, find.byTooltip('Kembali'));
      await tap(tester, find.text('Lanjut edit'));
      expect(canSave(tester), isTrue);
      await tap(tester, find.byTooltip('Kembalikan profil awal'));
      await tap(tester, find.text('Emoji klasik'));
      await tap(
        tester,
        find.byWidgetPredicate((w) => w is PlayerPortrait && w.id == '🐯'),
      );
      expect(canSave(tester), isTrue);
      expect(
        tester
            .widget<ProfileFramedAvatar>(find.byType(ProfileFramedAvatar))
            .emoji,
        '🐯',
      );
    },
  );
}
