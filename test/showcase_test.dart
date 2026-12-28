import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/video_link.dart';
import 'package:talents_local/widgets/showcase.dart';

import 'helpers.dart';

void main() {
  late TestApp app;
  setUp(() => app = TestApp());

  final now = DateTime(2026, 6, 30);
  Profile dated(String uid, {int? featured, int? created}) => Profile(
        uid: uid, name: uid, headline: '', category: '', country: 'TD', //
        province: '', city: '', bio: '', updatedAt: now,
        featuredAt:
            featured == null ? null : now.subtract(Duration(days: featured)),
        createdAt:
            created == null ? null : now.subtract(Duration(days: created)),
      );

  test('talent de la semaine : le dernier choisi, sept jours', () {
    expect(featuredOf([dated('a')], now), isNull);
    expect(featuredOf([dated('a', featured: 7)], now), isNull);
    expect(
        featuredOf([dated('a', featured: 5), dated('b', featured: 1)], now)!
            .uid,
        'b');
  });

  test('nouveaux talents : un mois, les plus récents d\'abord', () {
    final some = [dated('a', created: 9), dated('b', created: 2)];
    expect(newcomersOf([...some, dated('vieux', created: 40)], now), isEmpty);
    expect([
      for (final p in newcomersOf([...some, dated('c', created: 5)], now)) p.uid
    ], [
      'b',
      'c',
      'a'
    ]);
  });

  test('aperçu : YouTube seulement', () {
    const image = 'https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg';
    for (final url in [
      'https://youtu.be/dQw4w9WgXcQ?si=x',
      'https://www.youtube.com/watch?app=m&v=dQw4w9WgXcQ&t=3',
      'https://m.youtube.com/shorts/dQw4w9WgXcQ',
    ]) {
      expect(youtubePreview(url), image);
    }
    expect(youtubePreview('https://youtu.be/abc'), isNull);
    expect(youtubePreview('https://www.youtube.com/@chaine'), isNull);
    expect(youtubePreview('https://tiktok.com/v=dQw4w9WgXcQ'), isNull);
  });

  Future<void> tapMenu(WidgetTester tester, String label) async {
    await tester.tap(find.byTooltip('Plus d\'options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('l\'administrateur met en vedette et vérifie un talent',
      (tester) async {
    await app.profiles.saveProfile(sampleProfile('awa', name: 'Awa M.'));
    await app.pump(tester,
        auth: MockFirebaseAuth(
            signedIn: true, mockUser: googleUser('chef', email: adminEmail)));
    expect(find.text('Talent de la semaine'), findsNothing);
    await tester.tap(find.text('Awa M.'));
    await tester.pumpAndSettle();
    await tapMenu(tester, 'Choisir comme talent de la semaine');
    await tapMenu(tester, 'Accorder le badge « Vérifié »');
    expect(find.byIcon(Icons.verified), findsOneWidget);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(find.text('Talent de la semaine'), findsOneWidget);

    // Une recherche remplace la vitrine par ses résultats.
    await tester.enterText(find.byType(TextField), 'awa');
    await tester.pumpAndSettle();
    expect(find.text('Talent de la semaine'), findsNothing);
    expect(find.text('Awa M.'), findsOneWidget);

    // Changer de nom retire le badge ; le reste non.
    await app.profiles.saveProfile(
        sampleProfile('awa', name: 'Awa M.', headline: 'Styliste'));
    expect((await app.db.doc('profiles/awa').get())['verified'], isTrue);
    await app.profiles.saveProfile(sampleProfile('awa', name: 'Autre'));
    final data = (await app.db.doc('profiles/awa').get()).data()!;
    expect(data.containsKey('verified'), isFalse);
    expect(data.containsKey('featuredAt'), isTrue);
  });

  testWidgets('vitrine sur petit écran avec grand texte', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    for (final uid in ['a', 'b', 'c']) {
      await app.profiles.saveProfile(sampleProfile(uid,
          name: 'Un nom affiché vraiment très long $uid',
          headline: 'Couturière et formatrice en stylisme à domicile'));
    }
    await app.moderation.setFeatured('chef', sampleProfile('a'), true);
    await app.moderation.setVerified('chef', sampleProfile('a'), true);
    await app.pump(tester);
    for (var i = 0; i < 6; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -250));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    expect(find.byType(Showcase, skipOffstage: false), findsOneWidget);
  });
}
