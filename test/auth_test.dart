import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talents_local/screens/auth_screen.dart';
import 'package:talents_local/services/auth_service.dart';

import 'helpers.dart';

class FailingFirestore extends FakeFirebaseFirestore {
  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
}

// ignore: must_be_immutable, hérité de MockUser
class RecordingUser extends MockUser {
  final List<String> calls = [];

  @override
  Future<void> delete() async => calls.add('delete');
}

// Le simulateur crée sinon son propre utilisateur, sans suivi des appels.
class RecordingAuth extends MockFirebaseAuth {
  RecordingAuth(MockUser user) : super(mockUser: user);

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) =>
      signInWithEmailAndPassword(email: email, password: password);
}

void main() {
  late MockFirebaseAuth auth;
  late FakeFirebaseFirestore db;
  late AuthService service;

  setUp(() {
    auth = MockFirebaseAuth();
    db = FakeFirebaseFirestore();
    service = AuthService(auth: auth, firestore: db);
  });

  test('inscription : fiche publique sans e-mail', () async {
    await service.signUp(
      email: 'awa@example.com',
      password: 'secret1',
      username: ' Awa ',
    );
    final uid = auth.currentUser!.uid;
    final doc = await db.collection('users').doc(uid).get();
    expect(doc.data(), {'uid': uid, 'username': 'Awa'});
  });

  test('inscription sans fiche : le compte est supprimé', () async {
    final user = RecordingUser();
    final failing = AuthService(
      auth: RecordingAuth(user),
      firestore: FailingFirestore(),
    );
    await expectLater(
      failing.signUp(
        email: 'awa@example.com',
        password: 'secret1',
        username: 'Awa',
      ),
      throwsA(isA<FirebaseException>()),
    );
    expect(user.calls, ['delete']);
  });

  test('profil absent : nom de repli', () async {
    expect((await service.getUser('inconnu')).username, 'Utilisateur');
  });

  test('erreurs en français', () {
    String msg(String code) =>
        authErrorMessage(FirebaseAuthException(code: code));
    expect(msg('invalid-credential'), 'E-mail ou mot de passe incorrect.');
    expect(
        msg('email-already-in-use'), 'Un compte existe déjà avec cet e-mail.');
    expect(msg('weak-password'),
        'Mot de passe trop court (6 caractères minimum).');
    expect(msg('invalid-email'), 'Adresse e-mail invalide.');
    expect(msg('network-request-failed'), 'Pas de connexion Internet.');
    expect(msg('autre'), 'Une erreur est survenue. Réessayez.');
  });

  testWidgets('requireSignIn reprend l\'action après connexion',
      (tester) async {
    bool? result;
    await pumpScreen(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await requireSignIn(context),
          child: const Text('go'),
        ),
      ),
      auth: auth,
      db: db,
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextFormField, 'E-mail'), 'awa@example.com');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Mot de passe'), 'secret1');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Se connecter'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
    expect(find.byType(AuthScreen), findsNothing);
  });

  testWidgets('formulaire utilisable sur petit écran', (tester) async {
    useSmallScreen(tester);
    await pumpScreen(tester, const AuthScreen(), auth: auth, db: db);
    await tester.ensureVisible(find.text('Créer un compte'));
    await tester.tap(find.text('Créer un compte'));
    await tester.pumpAndSettle();
    expect(find.text('Nom affiché'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
