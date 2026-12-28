import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talents_local/widgets/like_button.dart';

import 'helpers.dart';

void main() {
  late TestApp app;
  setUp(() => app = TestApp());

  Future<void> addSamples() async {
    await app.profiles.saveProfile(sampleProfile('awa', name: 'Awa M.'));
    await app.profiles.saveProfile(sampleProfile('lea',
        name: 'Léa P.', country: 'FR', province: 'Bretagne', city: 'Brest'));
    await app.profiles.addPost('awa', id: 'p1', text: 'Collection de fête');
    await app.profiles.addPost('lea', id: 'p2', text: 'Concert à Brest');
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder tab(String label) => find.descendant(
      of: find.byType(NavigationBar), matching: find.text(label));

  testWidgets('fil : le pays, puis les favoris, puis la fiche', (tester) async {
    await addSamples();
    await app.pump(tester);
    await tap(tester, tab('Nouveautés'));
    expect(find.text('Collection de fête'), findsOneWidget);
    expect(find.text('Concert à Brest'), findsNothing);

    await tap(tester, find.widgetWithText(ChoiceChip, 'Mes favoris'));
    expect(find.textContaining('pour suivre ses activités'), findsOneWidget);
    await tap(tester, find.widgetWithText(ChoiceChip, 'Tchad'));
    await tap(tester, find.byTooltip('Ajouter aux favoris').hitTestable());
    await tap(tester, find.widgetWithText(ChoiceChip, 'Mes favoris'));
    expect(find.text('Collection de fête'), findsOneWidget);

    await tap(tester, find.text('Awa M.').hitTestable());
    expect(find.byTooltip('Partager cette fiche'), findsOneWidget);
  });

  test('fil : les plus récentes d\'abord, trois par talent', () async {
    await addSamples();
    for (var i = 0; i < 4; i++) {
      await app.db.doc('profiles/awa/posts/x$i').set({
        'text': 'x$i',
        'photoPaths': <String>[],
        'createdAt': DateTime(2030, 1, i + 1),
      });
    }
    await app.profiles.saveProfile(sampleProfile('cache', visible: false));
    await app.profiles.addPost('cache', id: 'p3', text: 'Cachée');
    expect([for (final (_, post) in await app.profiles.news()) post.id],
        ['x3', 'x2', 'x1', 'p2']);
    expect(await app.profiles.news(uids: ['cache']), isEmpty);
  });

  testWidgets('« j\'aime » : connexion, total, puis retrait', (tester) async {
    await addSamples();
    await app.pump(tester);
    await tap(tester, tab('Nouveautés'));
    Finder total(String text) =>
        find.descendant(of: find.byType(LikeButton), matching: find.text(text));
    await tap(tester, total('0'));
    await tap(tester, find.text('Continuer avec Google'));
    expect(total('1'), findsOneWidget);
    expect((await app.db.doc('profiles/awa/posts/p1').get())['likes'], 1);
    expect(
        (await app.db.collectionGroup('likes').get()).docs.single.id, 'awa_p1');

    // Dans la fiche, suivie en direct, le total n'est pas compté deux fois.
    await tap(tester, find.text('Awa M.').hitTestable());
    await tap(tester, total('1').hitTestable());
    expect(total('0').hitTestable(), findsOneWidget);
    expect((await app.db.doc('profiles/awa/posts/p1').get())['likes'], 0);
    expect((await app.db.collectionGroup('likes').get()).docs, isEmpty);
  });

  test('supprimer son compte retire ses « j\'aime »', () async {
    await addSamples();
    await app.profiles.setLiked('ben', 'awa', 'p1', true);
    await app.profiles.setLiked('ben', 'awa', 'p1', true);
    expect(await app.profiles.isLiked('ben', 'awa', 'p1'), isTrue);
    expect((await app.db.doc('profiles/awa/posts/p1').get())['likes'], 1);
    await app.profiles.deleteAll('ben');
    expect((await app.db.doc('profiles/awa/posts/p1').get())['likes'], 0);
    expect((await app.db.collectionGroup('likes').get()).docs, isEmpty);
  });

  testWidgets('Administration : jamais pour un autre compte Google',
      (tester) async {
    await app.pump(tester,
        auth: MockFirebaseAuth(signedIn: true, mockUser: googleUser('ben')));
    await tester.tap(find.byTooltip('Menu').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Mes favoris'), findsOneWidget);
    expect(find.text('Administration'), findsNothing);
  });

  testWidgets('petit écran, grand texte : le fil ne déborde pas',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await app.profiles.saveProfile(sampleProfile('awa',
        name: 'Un nom affiché vraiment très très long pour tester'));
    await app.profiles.addPost('awa',
        id: 'p1',
        text: 'Une activité avec beaucoup de texte. ' * 8,
        photos: [onePixel, onePixel, onePixel]);
    await app.pump(tester);
    await tester.tap(find.byIcon(Icons.campaign_outlined).first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(LikeButton));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
