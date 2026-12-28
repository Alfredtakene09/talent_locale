import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talents_local/models/account.dart';
import 'package:talents_local/models/moderation.dart';
import 'package:talents_local/services/auth_service.dart';

import 'helpers.dart';

void main() {
  late TestApp app;
  setUp(() => app = TestApp());

  Future<Map<String, dynamic>?> data(String path) async {
    await pumpEventQueue();
    return (await app.db.doc(path).get()).data();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  test('compteur : ajout, reprise, retrait, jamais négatif', () async {
    await app.accept('awa');
    await app.profiles.saveProfile(sampleProfile('awa'));
    for (var i = 0; i < 2; i++) {
      await app.profiles.addPost('awa', id: 'p1', text: 'Collection');
    }
    expect((await data('accounts/awa'))!['posts'], 1);
    final post = (await app.profiles.posts('awa').first).single;
    await app.profiles.deletePost('awa', post);
    expect((await data('accounts/awa'))!['posts'], 0);
    expect((await data('accounts/awa'))!['last'], 'posts/p1');

    // Activité publiée par une ancienne version, sans compteur.
    await app.db.doc('profiles/awa/posts/p0').set({'text': 'Ancienne'});
    await app.profiles
        .deletePost('awa', (await app.profiles.posts('awa').first).single);
    expect((await data('accounts/awa'))!['posts'], 0);
  });

  test('sanction puis levée : la fiche redevient comme avant', () async {
    final awa = sampleProfile('awa');
    await app.profiles.saveProfile(awa);
    Future<void> sanction(SanctionStatus status) =>
        app.moderation.sanction('chef', awa, status, reason: 'Arnaque');
    await sanction(SanctionStatus.warned);
    expect((await data('profiles/awa'))!['visible'], isTrue);
    await sanction(SanctionStatus.hidden);
    await sanction(SanctionStatus.banned);
    expect((await data('profiles/awa'))!['visible'], isFalse);
    await app.moderation.lift('chef', 'awa');
    expect((await data('profiles/awa'))!['visible'], isTrue);
    expect(await data('moderation/awa'), isNull);

    // Masquée par le talent lui-même : elle le reste.
    await app.profiles.setVisible('awa', false);
    await sanction(SanctionStatus.hidden);
    await app.moderation.lift('chef', 'awa');
    expect((await data('profiles/awa'))!['visible'], isFalse);
    expect(await app.moderation.log().first, hasLength(6));
  });

  test('supprimer son compte le ferme ; l\'administrateur, non', () async {
    await app.accept('awa');
    await app.profiles.saveProfile(sampleProfile('awa'));
    await app.moderation.deleteProfile('chef', sampleProfile('awa'));
    expect(await data('profiles/awa'), isNull);
    expect(Account.fromMap(await data('accounts/awa')).closed, isFalse);
    await app.profiles.deleteAll('awa');
    expect(Account.fromMap(await data('accounts/awa')).closed, isTrue);
  });

  testWidgets('administrateur : traiter un signalement et bannir',
      (tester) async {
    await app.profiles.saveProfile(sampleProfile('awa', name: 'Awa M.'));
    await app.profiles.report('ben', 'awa', 'Arnaque');
    await app.pump(tester,
        auth: MockFirebaseAuth(
            signedIn: true, mockUser: googleUser('chef', email: adminEmail)));
    await tester.tap(find.byTooltip('Menu').hitTestable());
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Administration'));
    expect(find.textContaining('Arnaque'), findsOneWidget);

    await tapVisible(tester, find.text('Awa M.').hitTestable());
    await tester.tap(find.byTooltip('Plus d\'options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bannir'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Appliquer'));
    expect(find.text('Appliquer'), findsOneWidget, reason: 'motif obligatoire');
    await tapVisible(tester, find.text('Arnaque').last);
    await tapVisible(tester, find.text('Appliquer'));
    expect(find.text('Compte banni'), findsOneWidget);
    expect((await app.db.doc('profiles/awa').get())['visible'], isFalse);

    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byTooltip('Marquer comme traité'));
    expect(find.text('Aucun signalement à traiter.'), findsOneWidget);
    await tapVisible(tester, find.text('Sanctions'));
    await tapVisible(tester, find.text('Lever'));
    expect(find.text('Aucune sanction en cours.'), findsOneWidget);
    await tapVisible(tester, find.text('Journal'));
    expect(find.textContaining('Sanction levée'), findsOneWidget);
    expect((await app.db.doc('profiles/awa').get())['visible'], isTrue);
  });

  testWidgets('administration en arabe, petit écran et grand texte',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({'language': 'ar'});
    await app.profiles.saveProfile(sampleProfile('awa', name: 'Awa M.'));
    await app.profiles.report('ben', 'awa', 'Faux numéro ou fausse identité');
    await app.pump(tester,
        auth: MockFirebaseAuth(
            signedIn: true, mockUser: googleUser('chef', email: adminEmail)));
    await tester.tap(find.byIcon(Icons.menu).hitTestable());
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('قواعد الاستخدام'));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu).hitTestable());
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('الإدارة'));
    for (final tab in ['الملفات', 'العقوبات', 'السجل', 'البلاغات']) {
      await tapVisible(tester, find.text(tab));
    }
    await tapVisible(tester, find.text('Awa M.').hitTestable());
    await tester.tap(find.byTooltip('خيارات أخرى'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('إنذار الموهبة'));
    await tapVisible(tester, find.text('احتيال'));
    await tapVisible(tester, find.text('تطبيق'));
    expect(find.text('إنذار'), findsOneWidget);
  });

  testWidgets('talent masqué : il lit le motif et ne se réaffiche pas',
      (tester) async {
    await app.accept('awa');
    await app.profiles.saveProfile(sampleProfile('awa'));
    await app.moderation.sanction(
        'chef', sampleProfile('awa'), SanctionStatus.hidden,
        reason: 'Contenu choquant', note: 'Changez la photo.');
    await app.pump(tester, auth: signedInAs('awa'));
    await tester.tap(find.text('Mon talent'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Changez la photo.'), findsOneWidget);
    await tapVisible(tester, find.text('Afficher'));
    expect((await app.db.doc('profiles/awa').get())['visible'], isFalse);
  });

  testWidgets('adresse non confirmée : publication expliquée, pas tentée',
      (tester) async {
    await app.pump(tester,
        auth: MockFirebaseAuth(
            signedIn: true,
            mockUser: MockUser(
                uid: 'awa', email: 'awa@example.com', isEmailVerified: false)));
    await tester.tap(find.text('Mon talent'));
    await tester.pumpAndSettle();
    expect(find.text('Confirmez votre adresse e-mail'), findsOneWidget);
    await tapVisible(tester, find.text('Créer ma fiche'));
    expect(
        find.text('Confirmez d\'abord votre adresse e-mail.'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
  });
}
