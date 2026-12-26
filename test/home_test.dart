import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talents_local/models/talent.dart';
import 'package:talents_local/models/user.dart';
import 'package:talents_local/screens/auth_screen.dart';
import 'package:talents_local/screens/chat_screen.dart';
import 'package:talents_local/screens/home_screen.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/talent_service.dart';

import 'helpers.dart';

class CountingTalentService extends TalentService {
  CountingTalentService({super.auth, super.firestore});
  int calls = 0;

  @override
  Stream<List<Talent>> getAllTalents() {
    calls++;
    return super.getAllTalents();
  }
}

class SlowAuthService extends AuthService {
  SlowAuthService({super.auth, super.firestore});
  final user = Completer<UserModel>();

  @override
  Future<UserModel> getUser(String uid) => user.future;
}

void main() {
  late FakeFirebaseFirestore db;

  setUp(() async {
    db = FakeFirebaseFirestore();
    Future<void> add(String id, String user, String title, String category,
            String city, int day) =>
        db.collection('talents').doc(id).set({
          'userId': user,
          'title': title,
          'description': 'Description complète',
          'categories': [category],
          'location': city,
          'createdAt': Timestamp.fromDate(DateTime(2026, 1, day)),
          'isAvailable': true,
        });
    await add('t1', 'awa', 'Cours de guitare', 'Musique', 'Cotonou', 2);
    await add('t2', 'ben', 'Salsa', 'Danse', 'Porto-Novo', 1);
    await db
        .collection('users')
        .doc('awa')
        .set({'uid': 'awa', 'username': 'Awa'});
  });

  Finder city() => find.widgetWithText(TextField, 'Ville');

  testWidgets('filtre par ville', (tester) async {
    await pumpScreen(tester, const HomeScreen(),
        auth: MockFirebaseAuth(), db: db);
    expect(find.text('Salsa'), findsOneWidget);
    await tester.enterText(city(), 'coto');
    await tester.pumpAndSettle();
    expect(find.text('Cours de guitare'), findsOneWidget);
    expect(find.text('Salsa'), findsNothing);
  });

  testWidgets('aucun résultat', (tester) async {
    await pumpScreen(tester, const HomeScreen(),
        auth: MockFirebaseAuth(), db: db);
    await tester.enterText(city(), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Aucun talent trouvé'), findsOneWidget);
  });

  testWidgets('la saisie ne relance pas la requête', (tester) async {
    final auth = MockFirebaseAuth();
    final service = CountingTalentService(auth: auth, firestore: db);
    await pumpScreen(tester, const HomeScreen(),
        auth: auth, db: db, talentService: service);
    for (final text in ['c', 'co', 'cot']) {
      await tester.enterText(city(), text);
      await tester.pumpAndSettle();
    }
    expect(service.calls, 1);
  });

  testWidgets('publier sans compte ouvre la connexion', (tester) async {
    await pumpScreen(tester, const HomeScreen(),
        auth: MockFirebaseAuth(), db: db);
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsOneWidget);
  });

  testWidgets('se déconnecter', (tester) async {
    final auth = signedInAs('awa');
    await pumpScreen(tester, const HomeScreen(), auth: auth, db: db);
    await tester.tap(find.byIcon(Icons.account_circle));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Se déconnecter'));
    await tester.pumpAndSettle();
    expect(auth.currentUser, isNull);
  });

  testWidgets('détail de sa propre annonce', (tester) async {
    await pumpScreen(tester, const HomeScreen(),
        auth: signedInAs('awa'), db: db);
    await tester.tap(find.text('Cours de guitare'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Awa'), findsOneWidget);
    expect(find.text('Contacter'), findsNothing);
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Supprimer'));
    await tester.pumpAndSettle();
    expect((await db.collection('talents').doc('t1').get()).exists, isFalse);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Cours de guitare'), findsNothing);
  });

  testWidgets('détail de l\'annonce d\'un autre', (tester) async {
    await pumpScreen(tester, const HomeScreen(),
        auth: signedInAs('awa'), db: db);
    await tester.tap(find.text('Salsa'));
    await tester.pumpAndSettle();
    expect(find.text('Contacter'), findsOneWidget);
    expect(find.text('Supprimer'), findsNothing);
    expect(find.textContaining('Utilisateur'), findsOneWidget);
  });

  testWidgets('une ville longue ne déborde pas', (tester) async {
    tester.view.physicalSize = const Size(360, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await db
        .collection('talents')
        .doc('t1')
        .update({'location': 'Ville ' * 13});
    await pumpScreen(
      tester,
      const HomeScreen(),
      auth: MockFirebaseAuth(),
      db: db,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('double appui sur Contacter : un seul chat', (tester) async {
    final auth = signedInAs('awa');
    final service = SlowAuthService(auth: auth, firestore: db);
    await pumpScreen(
      tester,
      const HomeScreen(),
      auth: auth,
      db: db,
      authService: service,
    );
    await tester.tap(find.text('Salsa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Contacter'));
    await tester.pump();
    await tester.tap(find.text('Contacter'), warnIfMissed: false);
    await tester.pump();
    service.user.complete(UserModel(uid: 'ben', username: 'Ben'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen, skipOffstage: false), findsOneWidget);
  });
}
