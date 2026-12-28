import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

// ignore: must_be_immutable, hérité de MockUser
class CheckedUser extends MockUser {
  CheckedUser() : super(uid: 'awa', email: 'awa@example.com');
  bool deleted = false;

  @override
  Future<UserCredential> reauthenticateWithCredential(
      AuthCredential? credential) async {
    if ((credential as EmailAuthCredential).password != 'secret1') {
      throw FirebaseAuthException(code: 'wrong-password');
    }
    return FakeCredential();
  }

  @override
  Future<void> delete() async => deleted = true;
}

class FakeCredential extends Fake implements UserCredential {}

void main() {
  late TestApp app;
  setUp(() => app = TestApp());

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openMyTalent(WidgetTester tester, MockFirebaseAuth auth) async {
    await app.pump(tester, auth: auth);
    await tester.tap(find.text('Mon talent'));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String label, String option) async {
    await tapVisible(
        tester, find.widgetWithText(DropdownButtonFormField<String>, label));
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  testWidgets('s\'inscrire, créer sa fiche, apparaître dans l\'annuaire',
      (tester) async {
    await openMyTalent(tester, MockFirebaseAuth());
    await tapVisible(tester, find.text('Promouvoir mon talent'));
    await tester.enterText(field('E-mail'), 'awa@example.com');
    await tester.enterText(field('Mot de passe'), 'secret1');
    await tapVisible(tester, find.text('Créer mon compte'));
    await tapVisible(tester, find.text('Créer ma fiche'));

    // Règles à accepter une seule fois, case non cochée d'avance.
    await tapVisible(tester, find.text('Accepter et continuer'));
    expect(find.text('Ajouter une photo'), findsNothing);
    await tapVisible(tester, find.byType(CheckboxListTile));
    await tapVisible(tester, find.text('Accepter et continuer'));

    await tapVisible(tester, find.text('Ajouter une photo'));
    await tester.enterText(field('Nom affiché'), 'Awa M.');
    await tester.enterText(field('Métier ou talent'), 'Couturière');
    await choose(tester, 'Catégorie', 'Couture et mode');
    await choose(tester, 'Province', 'Batha');
    await tester.enterText(field('Ville'), 'Ati');
    await tester.enterText(field('Présentation'), 'Tenues sur mesure.');

    // Sans contact : refusé, saisie conservée.
    await tapVisible(tester, find.text('Publier ma fiche'));
    expect(find.text('Indiquez au moins un moyen de contact'), findsOneWidget);
    expect(find.text('Tenues sur mesure.'), findsOneWidget);

    await tester.enterText(field('WhatsApp'), '66 00 00 00');
    await tapVisible(tester, find.text('Publier ma fiche'));
    expect(find.text('Publier une activité'), findsOneWidget);

    final docs = (await app.db.collection('profiles').get()).docs;
    expect(docs.single.data()['whatsapp'], '+23566000000');
    // L'e-mail de connexion n'est jamais publié.
    expect(docs.single.data().containsKey('email'), isFalse);
    expect(app.photos.stored, {docs.single.data()['photoPath']});

    await tester.tap(find.text('Accueil'));
    await tester.pumpAndSettle();
    expect(find.text('Ati, Batha'), findsOneWidget);
  });

  testWidgets('publier une activité : lien refusé, échec, puis succès',
      (tester) async {
    await app.accept('awa');
    await app.profiles.saveProfile(sampleProfile('awa'));
    await openMyTalent(tester, signedInAs('awa'));
    await tapVisible(tester, find.text('Publier une activité'));
    await tester.enterText(field('Votre activité'), 'Nouvelle collection');
    await tapVisible(tester, find.textContaining('Ajouter des photos'));
    await tester.enterText(
        field('Lien vidéo (facultatif)'), 'https://youtube.com.evil.td/x');
    await tapVisible(tester, find.text('Publier'));
    expect(find.textContaining('Collez un lien'), findsOneWidget);

    await tester.enterText(
        field('Lien vidéo (facultatif)'), 'https://vm.tiktok.com/x/');
    app.photos.failOn = (_) => true;
    await tapVisible(tester, find.text('Publier'));
    expect(find.textContaining('Activité non publiée'), findsOneWidget);
    expect(find.text('Nouvelle collection'), findsOneWidget);

    app.photos.failOn = (_) => false;
    await tapVisible(tester, find.text('Publier'));
    final posts = await app.profiles.posts('awa').first;
    expect(posts.single.videoUrl, 'https://vm.tiktok.com/x/');
    expect(posts.single.photoPaths, hasLength(1));

    await tapVisible(tester, find.byTooltip('Supprimer cette activité'));
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    expect(find.text('Nouvelle collection'), findsNothing);
    expect(app.photos.stored, isEmpty);
  });

  testWidgets('masquer puis réafficher sa fiche', (tester) async {
    await app.accept('awa');
    await app.profiles.saveProfile(sampleProfile('awa', name: 'Awa M.'));
    await openMyTalent(tester, signedInAs('awa'));
    await tester.tap(find.byTooltip('Compte'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masquer ma fiche'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masquer'));
    await tester.pumpAndSettle();
    expect(find.text('Votre fiche est masquée'), findsOneWidget);
    expect(await app.profiles.visibleProfiles().first, isEmpty);
    await tester.tap(find.text('Afficher'));
    await tester.pumpAndSettle();
    expect(await app.profiles.visibleProfiles().first, hasLength(1));
  });

  testWidgets('supprimer son compte : rien ne part sans le bon mot de passe',
      (tester) async {
    await app.profiles.saveProfile(sampleProfile('awa'), newPhoto: onePixel);
    final user = CheckedUser();
    await openMyTalent(
        tester, MockFirebaseAuth(signedIn: true, mockUser: user));
    await tester.tap(find.byTooltip('Compte'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer mon compte'));
    await tester.pumpAndSettle();

    Future<void> tryWith(String password) async {
      await tester.enterText(find.byType(TextField).last, password);
      await tester.tap(find.text('Supprimer'));
      await tester.pumpAndSettle();
    }

    await tryWith('faux');
    expect(find.text('E-mail ou mot de passe incorrect.'), findsOneWidget);
    expect(await app.profiles.visibleProfiles().first, hasLength(1));
    expect(app.photos.stored, hasLength(1));

    await tryWith('secret1');
    expect(user.deleted, isTrue);
    expect(await app.profiles.visibleProfiles().first, isEmpty);
    expect(app.photos.stored, isEmpty);
  });

  testWidgets('s\'inscrire avec Google, ou annuler', (tester) async {
    await openMyTalent(tester, MockFirebaseAuth(mockUser: googleUser('ben')));
    await tapVisible(tester, find.text('Promouvoir mon talent'));
    app.googleToken = null;
    await tapVisible(tester, find.text('Continuer avec Google'));
    expect(find.text('Créer mon compte'), findsOneWidget);
    app.googleToken = 'jeton';
    await tapVisible(tester, find.text('Continuer avec Google'));
    expect(find.text('Créer ma fiche'), findsOneWidget);
  });

  testWidgets('supprimer un compte Google : sans mot de passe, annulable',
      (tester) async {
    await app.profiles.saveProfile(sampleProfile('ben'));
    await openMyTalent(
        tester, MockFirebaseAuth(signedIn: true, mockUser: googleUser('ben')));
    await tester.tap(find.byTooltip('Compte'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer mon compte'));
    await tester.pumpAndSettle();
    expect(find.text('Votre mot de passe'), findsNothing);
    app.googleToken = null;
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    expect(await app.profiles.visibleProfiles().first, hasLength(1));
    app.googleToken = 'jeton';
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    expect(await app.profiles.visibleProfiles().first, isEmpty);
  });

  testWidgets('photo non envoyée : la fiche est gardée et la photo signalée',
      (tester) async {
    await app.accept('awa');
    await app.profiles.saveProfile(sampleProfile('awa'), newPhoto: onePixel);
    final before = app.photos.stored.single;
    await openMyTalent(tester, signedInAs('awa'));
    await tapVisible(tester, find.text('Modifier ma fiche'));
    await tapVisible(tester, find.text('Changer la photo'));
    await tester.enterText(field('Nom affiché'), 'Awa Nouvelle');
    await tester.pumpAndSettle();
    app.photos.failOn = (_) => true;
    await tapVisible(tester, find.text('Enregistrer'));
    expect(find.textContaining('la photo n\'a pas pu être envoyée'),
        findsOneWidget);
    final saved = await app.db.doc('profiles/awa').get();
    expect(saved['name'], 'Awa Nouvelle');
    expect(saved['photoPath'], before);
    expect(app.photos.stored, {before});
  });
}
