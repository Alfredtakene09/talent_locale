import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:talents_local/share_text.dart';

import 'helpers.dart';

void main() {
  late TestApp app;
  setUp(() => app = TestApp());

  Future<void> openCard(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Partager cette fiche'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Carte avec QR code'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Carte avec QR code'));
    await tester.pumpAndSettle();
  }

  testWidgets('carte avec QR code, envoyée comme image', (tester) async {
    await app.profiles.saveProfile(sampleProfile('awa', name: 'Awa M.'));
    await app.pump(tester);
    await tester.tap(find.text('Awa M.'));
    await tester.pumpAndSettle();
    await openCard(tester);
    expect(find.byType(QrImageView), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('Partager la carte'));
      for (var i = 0; i < 50 && app.sharedImages.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    });
    await tester.pumpAndSettle();
    // Signature d'un fichier PNG.
    expect(app.sharedImages.single.take(4), [0x89, 0x50, 0x4E, 0x47]);
    expect(app.shared.single, endsWith(profileLink('awa')));
  });

  testWidgets('petit écran, grand texte : la carte ne déborde pas',
      (tester) async {
    tester.view.physicalSize = const Size(320, 560);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await app.profiles.saveProfile(sampleProfile('awa',
        name: 'Un nom affiché vraiment très très long pour tester',
        headline: 'Couturière et formatrice en stylisme à domicile'));
    await app.pump(tester);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.textContaining('Un nom affiché'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Un nom affiché'));
    await tester.pumpAndSettle();
    await openCard(tester);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('disponibilité : choisie par le talent, vue sur l\'accueil',
      (tester) async {
    await app.accept('awa');
    await app.profiles.saveProfile(sampleProfile('awa', name: 'Awa M.'));
    await app.pump(tester, auth: signedInAs('awa'));
    expect(find.text('Occupé'), findsNothing);
    await tester.tap(find.text('Mon talent'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Occupé'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Occupé'));
    await tester.pumpAndSettle();
    expect((await app.db.doc('profiles/awa').get())['availability'], 'busy');
    // Modifier la fiche ne l'efface pas.
    await app.profiles.saveProfile(sampleProfile('awa', name: 'Awa M.'));
    expect((await app.db.doc('profiles/awa').get())['availability'], 'busy');
    await tester.tap(find.text('Accueil'));
    await tester.pumpAndSettle();
    expect(find.text('Occupé').hitTestable(), findsOneWidget);
  });

  testWidgets('une fiche masquée ne se partage pas', (tester) async {
    await app.profiles.saveProfile(sampleProfile('awa', visible: false));
    await app.pump(tester, auth: signedInAs('awa'));
    await tester.tap(find.text('Mon talent'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Partager ma fiche'));
    await tester.tap(find.text('Partager ma fiche'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Affichez d\'abord'), findsOneWidget);
    expect(find.text('Envoyer le lien'), findsNothing);
  });

  test('le lien partagé mène à la page web', () {
    expect(Uri.parse(profileLink('awa')).path, '/t/awa');
    expect(File('firebase.json').readAsStringSync(), contains('"/t/*"'));
    expect(File('site/fiche.html').existsSync(), isTrue);
  });
}
