import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/models/review.dart';

import 'helpers.dart';

void main() {
  late TestApp app;
  setUp(() => app = TestApp());

  Review review(String author, int rating) => Review(
      authorUid: author,
      authorName: 'Client $author',
      rating: rating,
      text: 'Avis de $author',
      updatedAt: DateTime(2026));

  Future<Profile> awa() async {
    // Le faux Firestore n'attend pas les écritures d'une transaction.
    await pumpEventQueue();
    return (await app.profiles.profile('awa').first)!;
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  test('la note suit les avis : ajout, modification, retrait', () async {
    await app.profiles.saveProfile(sampleProfile('awa'));
    await app.profiles.saveReview('awa', review('ben', 5));
    await app.profiles.saveReview('awa', review('zoe', 2));
    expect((await awa()).rating, 3.5);
    await app.profiles.saveReview('awa', review('ben', 4));
    expect((await awa()).ratingCount, 2);
    expect((await awa()).rating, 3);
    // Modifier sa fiche garde la note.
    await app.profiles.saveProfile(sampleProfile('awa', name: 'Awa M.'));
    expect((await awa()).rating, 3);
    await app.profiles.deleteReview('awa', 'zoe');
    await app.profiles.deleteReview('awa', 'zoe');
    expect((await awa()).ratingCount, 1);
    expect((await awa()).rating, 4);
  });

  test('supprimer un compte efface ses avis donnés et reçus', () async {
    await app.profiles.saveProfile(sampleProfile('awa'));
    await app.profiles.saveProfile(sampleProfile('ben'));
    await app.profiles.saveReview('awa', review('ben', 5));
    await app.profiles.saveReview('awa', review('zoe', 3));
    await app.profiles.saveReview('ben', review('awa', 1));
    await app.profiles.deleteAll('ben');
    expect((await awa()).ratingCount, 1);
    expect((await awa()).rating, 3);
    final left = await app.db.collectionGroup('reviews').get();
    expect(left.docs.single['authorUid'], 'zoe');
  });

  test('mieux notés : un seul 5 ne dépasse pas vingt bons avis', () {
    Profile rated(String uid, int count, int sum) => Profile.fromMap(
        uid, {'name': uid, 'ratingCount': count, 'ratingSum': sum});
    final sorted = filterProfiles(
        [rated('nul', 4, 4), rated('un', 1, 5), rated('vingt', 20, 96)],
        sort: ProfileSort.rating);
    expect([for (final p in sorted) p.uid], ['vingt', 'un', 'nul']);
  });

  testWidgets('visiteur : Google, note obligatoire, avis publié puis retiré',
      (tester) async {
    await app.accept('ben');
    await app.profiles.saveProfile(sampleProfile('awa', name: 'Awa M.'));
    await app.pump(tester, auth: MockFirebaseAuth(mockUser: googleUser('ben')));
    await tapVisible(tester, find.text('Awa M.'));
    expect(find.text('Aucun avis pour le moment.'), findsOneWidget);

    // Choix du compte annulé : rien ne se passe.
    app.googleToken = null;
    await tapVisible(tester, find.text('Donner mon avis'));
    await tapVisible(tester, find.text('Continuer avec Google'));
    expect(find.text('Publier mon avis'), findsNothing);

    app.googleToken = 'jeton';
    await tapVisible(tester, find.text('Donner mon avis'));
    await tapVisible(tester, find.text('Continuer avec Google'));
    expect(find.text('Ben Google'), findsOneWidget);
    await tapVisible(tester, find.text('Publier mon avis'));
    expect(find.textContaining('Choisissez une note'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('4 étoiles'));
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Commentaire (facultatif)'),
        'Très soigné');
    await tapVisible(tester, find.text('Publier mon avis'));
    expect(find.text('Très soigné'), findsOneWidget);
    expect(find.text('4,0 (1)'), findsOneWidget);
    expect(app.reviewsAsked, 1);
    expect(find.byTooltip('Signaler cet avis'), findsNothing);

    await tapVisible(tester, find.text('Modifier mon avis'));
    await tapVisible(tester, find.text('Supprimer mon avis'));
    await tapVisible(tester, find.text('Supprimer'));
    expect(find.text('Aucun avis pour le moment.'), findsOneWidget);
    final profile = await app.db.doc('profiles/awa').get();
    expect(profile['ratingCount'], 0);
  });

  testWidgets('le talent voit ses avis, les signale, ne se note pas',
      (tester) async {
    await app.profiles.saveProfile(sampleProfile('awa', name: 'Awa M.'));
    await app.profiles.saveReview('awa', review('ben', 1));
    await app.pump(tester,
        auth: MockFirebaseAuth(signedIn: true, mockUser: googleUser('awa')));
    expect(find.text('1,0 (1)'), findsOneWidget);
    await tapVisible(tester, find.text('Mon talent'));
    expect(find.text('Donner mon avis'), findsNothing);
    await tapVisible(tester, find.byTooltip('Signaler cet avis'));
    await tapVisible(tester, find.text('Contenu choquant'));
    final report = (await app.db.collection('reports').get()).docs.single;
    expect(report['reviewUid'], 'ben');
  });
}
