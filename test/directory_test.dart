import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  late TestApp app;
  setUp(() => app = TestApp());

  Future<void> addSamples() async {
    await app.profiles.saveProfile(sampleProfile('awa', name: 'Awa M.'));
    await app.profiles.saveProfile(sampleProfile('issa',
        name: 'Issa D.',
        headline: 'Guitariste',
        category: 'Musique',
        province: 'Logone Occidental',
        city: 'Moundou'));
  }

  testWidgets('visiteur sans compte : filtrer, ouvrir une fiche, contacter',
      (tester) async {
    await addSamples();
    await app.profiles.addPost('issa',
        id: 'p1',
        text: 'Concert samedi',
        photos: [onePixel, onePixel, onePixel],
        videoUrl: 'https://youtu.be/abc');
    await app.pump(tester);
    expect(find.text('Awa M.'), findsOneWidget);
    expect(find.text('Issa D.'), findsOneWidget);
    expect(find.text('TALENTS LOCAUX'), findsOneWidget);
    expect({
      for (final pill in ['Tchad ▾', 'Provinces ▾', 'Actifs ▾'])
        tester.getCenter(find.text(pill)).dy
    }, hasLength(1));

    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Musique'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Musique'));
    await tester.pumpAndSettle();
    expect(find.text('Awa M.'), findsNothing);

    await tester.tap(find.text('Issa D.'));
    await tester.pumpAndSettle();
    expect(
        find.text('Guitariste · Moundou, Logone Occidental'), findsOneWidget);
    // Seul WhatsApp est renseigné.
    expect(find.text('Appeler'), findsNothing);
    expect(find.text('E-mail'), findsNothing);
    await tester.tap(find.text('WhatsApp'));
    expect(
        app.opened.single.toString(), startsWith('https://wa.me/23566000000'));

    await tester.scrollUntilVisible(find.text('Voir la vidéo sur YouTube'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Concert samedi'), findsOneWidget);
    await tester.ensureVisible(find.text('Voir la vidéo sur YouTube'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voir la vidéo sur YouTube'));
    expect(app.opened.last.toString(), 'https://youtu.be/abc');
    expect(tester.takeException(), isNull);
  });

  testWidgets('province sans résultat, puis filtres effacés', (tester) async {
    await addSamples();
    await app.pump(tester);
    await tester.tap(find.text('Provinces ▾'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batha').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Aucun talent ne correspond'), findsOneWidget);
    await tester.ensureVisible(find.text('Effacer les filtres'));
    await tester.tap(find.text('Effacer les filtres'));
    await tester.pumpAndSettle();
    expect(find.text('Awa M.'), findsOneWidget);
  });

  testWidgets('recherche', (tester) async {
    await addSamples();
    await app.pump(tester);
    await tester.enterText(find.byType(TextField), 'couturiere');
    await tester.pumpAndSettle();
    expect(find.text('Awa M.'), findsOneWidget);
    expect(find.text('Issa D.'), findsNothing);
  });

  testWidgets('WhatsApp absent : le numéro reste copiable', (tester) async {
    await addSamples();
    app.canOpen = false;
    await app.pump(tester);
    await tester.tap(find.text('Awa M.'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('WhatsApp'));
    await tester.pumpAndSettle();
    expect(find.text('+23566000000'), findsOneWidget);
    expect(find.text('Copier'), findsOneWidget);
  });

  testWidgets('petit écran et grand texte : rien ne déborde', (tester) async {
    tester.view.physicalSize = const Size(320, 560);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await app.profiles.saveProfile(sampleProfile('awa',
        name: 'Un nom affiché vraiment très très long pour tester',
        headline: 'Couturière et formatrice en stylisme à domicile',
        city: 'Une ville au nom interminable',
        phone: '+23566000000',
        email: 'awa@example.com'));
    await app.pump(tester);
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.textContaining('Un nom affiché'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Un nom affiché'));
    await tester.pumpAndSettle();
    expect(find.text('Appeler'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
