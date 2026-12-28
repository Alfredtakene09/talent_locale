import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talents_local/services/zone.dart';

import 'helpers.dart';

void main() {
  late TestApp app;
  setUp(() => app = TestApp());

  Future<void> addSamples() async {
    await app.profiles.saveProfile(sampleProfile('awa', name: 'Awa M.'));
    await app.profiles.saveProfile(sampleProfile('lea',
        name: 'Léa P.',
        country: 'FR',
        province: 'Île-de-France',
        city: 'Paris'));
    await app.profiles.saveProfile(sampleProfile('tom',
        name: 'Tom B.', country: 'FR', province: 'Bretagne', city: 'Brest'));
  }

  Future<void> chooseCountry(
      WidgetTester tester, String current, String search, String name) async {
    await tester.tap(find.widgetWithText(ActionChip, '$current ▾'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, search);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, name));
    await tester.pumpAndSettle();
  }

  testWidgets('le pays du téléphone d\'abord, puis un autre, puis le monde',
      (tester) async {
    await addSamples();
    await app.pump(tester);
    expect(find.text('Awa M.'), findsOneWidget);
    expect(find.text('Léa P.'), findsNothing);

    await chooseCountry(tester, 'Tchad', 'fran', 'France');
    expect(find.text('Awa M.'), findsNothing);
    expect(find.text('Léa P.'), findsOneWidget);
    // Régions proposées : celles des fiches du pays.
    await tester.tap(find.text('Régions ▾'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bretagne').last);
    await tester.pumpAndSettle();
    expect(find.text('Tom B.'), findsOneWidget);
    expect(find.text('Léa P.'), findsNothing);

    // Gardé au redémarrage.
    await tester.pumpWidget(const SizedBox());
    await app.pump(tester);
    expect(find.text('Tom B.'), findsOneWidget);
    expect(find.text('Léa P.'), findsNothing);

    // Trois inscrits récents : aussi dans « Nouveaux talents ».
    await chooseCountry(tester, 'France', '', 'Monde entier');
    expect(find.text('Nouveaux talents'), findsOneWidget);
    expect(find.text('Awa M.'), findsWidgets);
    expect(find.text('Paris, Île-de-France, France'), findsWidgets);
  });

  testWidgets('pays sans talent : voir au-delà en un geste', (tester) async {
    await addSamples();
    app.phoneCountry = 'CM';
    await app.pump(tester);
    expect(find.text('Awa M.'), findsNothing);
    await tester.tap(find.text('Voir dans le monde entier'));
    await tester.pumpAndSettle();
    expect(find.text('Awa M.'), findsWidgets);
    expect(find.text('Léa P.'), findsWidgets);
  });

  testWidgets('un favori d\'un autre pays reste dans les favoris',
      (tester) async {
    await addSamples();
    await app.pump(tester);
    await chooseCountry(tester, 'Tchad', '', 'Monde entier');
    // L'ordre de la rangée dépend de l'heure d'inscription.
    await tester.ensureVisible(find.text('Léa P.').first);
    await tester.pumpAndSettle();
    await tester.tap(find
        .descendant(
            of: find.ancestor(
                of: find.text('Léa P.').first, matching: find.byType(Card)),
            matching: find.byTooltip('Ajouter aux favoris'))
        .first);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    await chooseCountry(tester, 'Monde entier', 'tchad', 'Tchad');
    await tester.tap(find.byTooltip('Menu').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mes favoris'));
    await tester.pumpAndSettle();
    expect(find.text('Léa P.'), findsOneWidget);
    expect(find.text('Paris, Île-de-France, France'), findsOneWidget);
  });

  testWidgets('créer une fiche en France', (tester) async {
    await app.accept('lea');
    app.phoneCountry = 'FR';
    await app.pump(tester, auth: signedInAs('lea'));
    Future<void> tapVisible(Finder finder) async {
      await app.accept('awa');
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Finder field(String label) => find.widgetWithText(TextFormField, label);
    await tapVisible(find.text('Mon talent'));
    await tapVisible(find.text('Créer ma fiche'));
    await tester.enterText(field('Nom affiché'), 'Léa P.');
    await tester.enterText(field('Métier ou talent'), 'Photographe');
    await tapVisible(
        find.widgetWithText(DropdownButtonFormField<String>, 'Catégorie'));
    await tester.tap(find.text('Photo et vidéo').last);
    await tester.pumpAndSettle();
    expect(find.text('France'), findsOneWidget);
    await tester.enterText(field('Région ou province'), 'Île-de-France');
    await tester.enterText(field('Ville'), 'Paris');
    await tester.enterText(field('Présentation'), 'Portraits et mariages.');
    await tester.enterText(field('WhatsApp'), '06 12 34 56 78');
    await tapVisible(find.text('Publier ma fiche'));
    final data = (await app.db.doc('profiles/lea').get()).data()!;
    expect(data['country'], 'FR');
    expect(data['province'], 'Île-de-France');
    expect(data['whatsapp'], '+33612345678');
  });

  testWidgets('pays du téléphone : réseau, sinon langue, sinon Tchad',
      (tester) async {
    String? network = 'cm';
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('talents_local/country'), (_) async => network);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    expect(await phoneCountry(), 'CM');
    network = null;
    tester.platformDispatcher.localeTestValue = const Locale('fr', 'CA');
    expect(await phoneCountry(), 'CA');
    tester.platformDispatcher.localeTestValue = const Locale('fr');
    expect(await phoneCountry(), 'TD');
  });
}
