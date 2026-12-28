import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talents_local/models/moderation.dart';
import 'package:talents_local/models/talent_request.dart';
import 'package:talents_local/services/app_version.dart';
import 'package:talents_local/services/auth_service.dart';

import 'helpers.dart';

TalentRequest sampleRequest(String uid,
        {String text = 'Une couturière pour samedi',
        String category = 'Couture et mode',
        String country = 'TD'}) =>
    TalentRequest(
      uid: uid,
      name: 'Zoé',
      text: text,
      category: category,
      country: country,
      province: country == 'TD' ? 'Batha' : 'Bretagne',
      city: 'Ati',
      whatsapp: '+23566000000',
      createdAt: DateTime.now(),
    );

void main() {
  late TestApp app;
  setUp(() => app = TestApp());

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openTab(WidgetTester tester) => tap(
      tester,
      find.descendant(
          of: find.byType(NavigationBar),
          matching: find.byIcon(Icons.person_search_outlined)));

  Future<bool> exists(String uid) async =>
      (await app.db.doc('requests/$uid').get()).exists;

  testWidgets('publier, modifier puis supprimer sa demande', (tester) async {
    await app.accept('ben');
    await app.pump(tester,
        auth: MockFirebaseAuth(signedIn: true, mockUser: googleUser('ben')));
    await openTab(tester);
    expect(find.textContaining('Aucune demande'), findsOneWidget);
    await tap(tester, find.text('Publier ma demande'));
    Finder field(String label) => find.widgetWithText(TextFormField, label);
    await tester.enterText(
        field('Ce que vous cherchez'), 'Un guitariste pour samedi');
    await tap(tester, find.text('Catégorie'));
    await tap(tester, find.text('Musique').last);
    await tap(tester, find.text('Province'));
    await tap(tester, find.text('Batha').last);
    await tester.enterText(field('Ville'), 'Ati');
    await tap(tester, find.text('Publier ma demande'));
    expect(find.text('Indiquez au moins un moyen de contact'), findsOneWidget);
    await tester.enterText(field('WhatsApp'), '66 00 00 00');
    await tap(tester, find.text('Publier ma demande'));
    expect(find.text('Un guitariste pour samedi'), findsOneWidget);
    expect(
        (await app.db.doc('requests/ben').get())['whatsapp'], '+23566000000');
    // Sa propre demande : ni contact, ni signalement.
    expect(find.text('WhatsApp'), findsNothing);

    await tap(tester, find.text('Modifier ma demande'));
    await tap(tester, find.text('Supprimer ma demande'));
    await tap(tester, find.text('Supprimer'));
    expect(await exists('ben'), isFalse);
    expect(find.textContaining('Aucune demande'), findsOneWidget);
  });

  testWidgets('visiteur : catégorie, réponse par WhatsApp, signalement',
      (tester) async {
    await app.profiles.saveRequest(sampleRequest('zoe'));
    await app.profiles.saveRequest(
        sampleRequest('lea', text: 'Un concert à Brest', country: 'FR'));
    await app.profiles.saveRequest(sampleRequest('vieux', text: 'Trop ancien'));
    await app.db.doc('requests/vieux').update({
      'createdAt':
          Timestamp.fromDate(DateTime.now().subtract(const Duration(days: 31)))
    });
    await app.pump(tester);
    await openTab(tester);
    expect(find.text('Une couturière pour samedi'), findsOneWidget);
    expect(find.text('Un concert à Brest'), findsNothing);
    expect(find.text('Trop ancien'), findsNothing);
    await tap(tester, find.text('WhatsApp'));
    expect(app.opened.single.queryParameters['text'],
        contains('Une couturière pour samedi'));

    await tap(tester, find.byTooltip('Signaler cette demande'));
    await tap(tester, find.text('Arnaque'));
    await tap(tester, find.text('Continuer avec Google'));
    final report = (await app.db.collection('reports').get()).docs.single;
    expect(report['request'], isTrue);
    expect(report.id, endsWith('_zoe_request'));

    await tap(tester, find.text('Coiffure et beauté').hitTestable());
    expect(find.textContaining('Aucune demande'), findsOneWidget);
  });

  testWidgets('administrateur : demande signalée, puis supprimée',
      (tester) async {
    await app.profiles.saveRequest(sampleRequest('zoe'));
    await app.profiles.report('ben', 'zoe', 'Arnaque', request: true);
    await app.pump(tester,
        auth: MockFirebaseAuth(
            signedIn: true, mockUser: googleUser('chef', email: adminEmail)));
    await tap(tester, find.byTooltip('Menu').hitTestable());
    await tap(tester, find.text('Administration'));
    await tap(tester, find.text('Demande « Je cherche »'));
    await tap(tester, find.byTooltip('Plus d\'options'));
    await tap(tester, find.text('Supprimer la demande'));
    await tap(tester, find.text('Supprimer'));
    expect(await exists('zoe'), isFalse);
    expect(find.text('Cette demande n\'existe plus.'), findsOneWidget);
    expect((await app.moderation.log().first).single.action,
        LogAction.requestDeleted);
  });

  test('bannir ou supprimer le compte efface la demande', () async {
    await app.profiles.saveRequest(sampleRequest('zoe'));
    await app.moderation.sanction('chef', 'zoe', 'Zoé', SanctionStatus.warned,
        reason: 'Arnaque');
    expect(await exists('zoe'), isTrue);
    await app.moderation.sanction('chef', 'zoe', 'Zoé', SanctionStatus.banned,
        reason: 'Arnaque');
    expect(await exists('zoe'), isFalse);
    await app.profiles.saveRequest(sampleRequest('ben'));
    await app.profiles.deleteAll('ben');
    expect(await exists('ben'), isFalse);
  });

  test('mise à jour : au bon endroit, et seulement si elle existe', () async {
    Future<Uri?> update(int build, {bool fromPlay = false}) =>
        AppVersion(build: build, fromPlay: fromPlay, firestore: app.db)
            .update();
    expect(await update(9), isNull);
    await app.db.doc('config/app').set({'apk': 10, 'play': 9});
    expect(await update(9), downloadPage);
    expect(await update(10), isNull);
    expect(await update(0), isNull);
    expect(await update(9, fromPlay: true), isNull);
    expect(await update(8, fromPlay: true), storePage);
  });

  testWidgets('barre de mise à jour ; « Noter l\'app » sur le Play Store seul',
      (tester) async {
    await app.db.doc('config/app').set({'apk': 10, 'play': 10});
    app.build = 9;
    await app.pump(tester);
    await tap(tester, find.text('Mettre à jour'));
    expect(app.opened, [downloadPage]);
    await tap(tester, find.byTooltip('Plus tard'));
    expect(find.text('Mettre à jour'), findsNothing);
    await tap(tester, find.byTooltip('Menu').hitTestable());
    expect(find.text('Noter l\'app'), findsNothing);
  });

  testWidgets('app du Play Store : noter ouvre sa page', (tester) async {
    app.fromPlay = true;
    await app.pump(tester);
    await tap(tester, find.byTooltip('Menu').hitTestable());
    await tap(tester, find.text('Noter l\'app'));
    expect(app.opened, [storePage]);
  });

  testWidgets('petit écran, arabe, grand texte : rien ne déborde',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    SharedPreferences.setMockInitialValues({'language': 'ar'});
    await app.db.doc('config/app').set({'apk': 10});
    app.build = 9;
    await app.accept('ben');
    await app.profiles.saveRequest(sampleRequest('zoe'));
    await app.pump(tester,
        auth: MockFirebaseAuth(signedIn: true, mockUser: googleUser('ben')));
    await openTab(tester);
    await tester.ensureVisible(find.text('WhatsApp'));
    await tester.pumpAndSettle();
    await tap(tester, find.byType(FloatingActionButton));
    expect(tester.takeException(), isNull);
  });
}
