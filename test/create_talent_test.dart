import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talents_local/screens/create_talent_screen.dart';
import 'package:talents_local/screens/home_screen.dart';
import 'package:talents_local/services/talent_service.dart';

import 'helpers.dart';

class FailingTalentService extends TalentService {
  FailingTalentService({super.auth, super.firestore});

  @override
  Future<void> createTalent({
    required String id,
    required String title,
    required String description,
    required String category,
    required String location,
  }) async =>
      throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
}

class SlowTalentService extends TalentService {
  SlowTalentService({super.auth, super.firestore});
  final done = Completer<void>();

  @override
  Future<void> createTalent({
    required String id,
    required String title,
    required String description,
    required String category,
    required String location,
  }) =>
      done.future;
}

class OfflineFirestore extends FakeFirebaseFirestore {
  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async =>
      throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
}

Future<void> create(TalentService service, String id) => service.createTalent(
      id: id,
      title: 'Cours de guitare',
      description: 'Tous niveaux, à domicile.',
      category: 'Musique',
      location: 'Cotonou',
    );

Future<void> fill(
  WidgetTester tester, {
  String title = 'Cours de guitare',
}) async {
  await tester.enterText(find.widgetWithText(TextFormField, 'Titre'), title);
  await tester.enterText(find.widgetWithText(TextFormField, 'Description'),
      'Tous niveaux, à domicile.');
  await tester.enterText(
      find.widgetWithText(TextFormField, 'Ville'), ' Cotonou ');
  await tester.tap(find.text('Catégorie'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Musique').last);
  await tester.pumpAndSettle();
}

void main() {
  late MockFirebaseAuth auth;
  late FakeFirebaseFirestore db;

  setUp(() {
    auth = signedInAs('awa');
    db = FakeFirebaseFirestore();
  });

  testWidgets('un double appui publie une seule annonce', (tester) async {
    await pumpScreen(tester, const CreateTalentScreen(), auth: auth, db: db);
    await fill(tester);
    await tester.tap(find.text('Publier'));
    await tester.tap(find.text('Publier'), warnIfMissed: false);
    await tester.pumpAndSettle();
    final data = (await db.collection('talents').get()).docs.single.data();
    expect(data.keys.toSet(), {
      'userId',
      'title',
      'description',
      'categories',
      'location',
      'createdAt',
      'isAvailable',
    });
    expect(data['userId'], 'awa');
    expect(data['categories'], ['Musique']);
    expect(data['location'], 'Cotonou');
  });

  testWidgets('un titre d\'espaces est refusé', (tester) async {
    await pumpScreen(tester, const CreateTalentScreen(), auth: auth, db: db);
    await fill(tester, title: '     ');
    await tester.tap(find.text('Publier'));
    await tester.pumpAndSettle();
    expect(find.text('Entre 3 et 80 caractères'), findsOneWidget);
    expect((await db.collection('talents').get()).docs, isEmpty);
  });

  testWidgets('un échec conserve la saisie', (tester) async {
    await pumpScreen(
      tester,
      const CreateTalentScreen(),
      auth: auth,
      db: db,
      talentService: FailingTalentService(auth: auth, firestore: db),
    );
    await fill(tester);
    await tester.tap(find.text('Publier'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Publication impossible. Vérifiez votre connexion.'),
        findsOneWidget);
    expect(find.text('Cours de guitare'), findsOneWidget);
    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(button.onPressed, isNotNull);
  });

  testWidgets('petit écran', (tester) async {
    useSmallScreen(tester);
    await pumpScreen(tester, const CreateTalentScreen(), auth: auth, db: db);
    await tester.ensureVisible(find.text('Publier'));
    expect(tester.takeException(), isNull);
  });

  test('republier après une réponse perdue ne crée pas de doublon', () async {
    final service = TalentService(auth: auth, firestore: db);
    final id = service.newTalentId();
    await create(service, id);
    final before = (await db.collection('talents').doc(id).get()).data();
    await create(service, id);
    final docs = (await db.collection('talents').get()).docs;
    expect(docs.single.data(), before);
  });

  test('hors ligne, publier et supprimer échouent sans rien écrire', () async {
    final offline = OfflineFirestore();
    await offline.collection('talents').doc('t1').set({'userId': 'awa'});
    final service = TalentService(auth: auth, firestore: offline);
    await expectLater(create(service, 't2'), throwsA(isA<FirebaseException>()));
    await expectLater(
      service.deleteTalent('t1'),
      throwsA(isA<FirebaseException>()),
    );
    final docs = (await offline.collection('talents').get()).docs;
    expect(docs.single.id, 't1');
  });

  testWidgets('Retour pendant la publication garde l\'accueil', (tester) async {
    final service = SlowTalentService(auth: auth, firestore: db);
    await pumpScreen(
      tester,
      const HomeScreen(),
      auth: auth,
      db: db,
      talentService: service,
    );
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await fill(tester);
    await tester.tap(find.text('Publier'));
    await tester.pump();
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    service.done.complete();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
