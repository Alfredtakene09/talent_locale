import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talents_local/screens/favorites_screen.dart';
import 'package:talents_local/widgets/app_menu.dart';

import 'helpers.dart';

void main() {
  late TestApp app;
  setUp(() => app = TestApp());

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Menu').hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(AppMenu), findsOneWidget);
  }

  Future<void> tapMenu(WidgetTester tester, String label) async {
    final item =
        find.descendant(of: find.byType(AppMenu), matching: find.text(label));
    await tester.ensureVisible(item);
    await tester.pumpAndSettle();
    await tester.tap(item);
    await tester.pumpAndSettle();
    expect(find.byType(AppMenu), findsNothing);
  }

  testWidgets('le menu se ferme par son bouton, à côté, ou avec Retour',
      (tester) async {
    await app.pump(tester);
    await openMenu(tester);
    await tester.tap(find.byTooltip('Fermer le menu'));
    await tester.pumpAndSettle();
    expect(find.byType(AppMenu), findsNothing);

    await openMenu(tester);
    await tester.tapAt(const Offset(400, 300));
    await tester.pumpAndSettle();
    expect(find.byType(AppMenu), findsNothing);

    // Retour ferme le menu sans quitter l'onglet « Mon talent ».
    await openMenu(tester);
    await tapMenu(tester, 'Mon talent');
    expect(find.text('Promouvoir mon talent').hitTestable(), findsOneWidget);
    await openMenu(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AppMenu), findsNothing);
    expect(find.text('Promouvoir mon talent').hitTestable(), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Promouvoir mon talent').hitTestable(), findsNothing);
  });

  testWidgets('aide et à propos', (tester) async {
    await app.pump(tester);
    await openMenu(tester);
    await tapMenu(tester, 'Aide et conseils');
    expect(find.text('Trouver un talent'), findsOneWidget);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    await openMenu(tester);
    await tapMenu(tester, 'À propos');
    expect(find.textContaining('Une application Fredev'), findsOneWidget);
    await tester.tap(find.text('Fermer'));
    await tester.pumpAndSettle();
    await openMenu(tester);
    await tapMenu(tester, 'Confidentialité');
    expect(app.opened.single, privacyPolicy);
  });

  testWidgets('favoris : gardés après redémarrage, puis retirés',
      (tester) async {
    await app.profiles.saveProfile(sampleProfile('awa', name: 'Awa M.'));
    await app.profiles.saveProfile(sampleProfile('ben', name: 'Ben D.'));
    await app.pump(tester);
    final card =
        find.ancestor(of: find.text('Awa M.'), matching: find.byType(Card));
    await tester.tap(find.descendant(
        of: card, matching: find.byTooltip('Ajouter aux favoris')));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox());
    await app.pump(tester);
    await openMenu(tester);
    await tapMenu(tester, 'Mes favoris');
    Finder inFavorites(Finder finder) =>
        find.descendant(of: find.byType(FavoritesScreen), matching: finder);
    expect(inFavorites(find.text('Awa M.')), findsOneWidget);
    expect(inFavorites(find.text('Ben D.')), findsNothing);
    await tester.tap(inFavorites(find.byTooltip('Retirer des favoris')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Touchez le cœur'), findsOneWidget);
  });

  testWidgets('bloquer un talent, puis le débloquer', (tester) async {
    await app.profiles.saveProfile(sampleProfile('awa', name: 'Awa M.'));
    await app.pump(tester);
    await openMenu(tester);
    expect(find.text('Talents bloqués'), findsNothing);
    expect(find.text('Administration'), findsNothing);
    await tester.tap(find.byTooltip('Fermer le menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Awa M.'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Plus d\'options'));
    await tester.pumpAndSettle();
    expect(find.text('Bannir'), findsNothing);
    await tester.tap(find.text('Bloquer ce talent'));
    await tester.pumpAndSettle();
    expect(find.text('Awa M.'), findsNothing);
    await openMenu(tester);
    await tapMenu(tester, 'Talents bloqués');
    expect(find.text('Awa M.'), findsOneWidget);
    await tester.tap(find.text('Débloquer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    expect(find.text('Awa M.'), findsOneWidget);
  });

  testWidgets('partager et signaler une fiche', (tester) async {
    await app.profiles.saveProfile(sampleProfile('awa', name: 'Awa M.'));
    await app.pump(tester);
    await tester.tap(find.text('Awa M.'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Partager cette fiche'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Envoyer le lien'));
    await tester.pumpAndSettle();
    expect(
        app.shared.single,
        "Awa M., Couturière (N'Djamena, Tchad)\nWhatsApp : +23566000000\n"
        'Trouvé sur Talents Locaux\n'
        'https://talent-local-3ea09.web.app/t/awa');

    await tester.tap(find.byTooltip('Signaler cette fiche'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect((await app.db.collection('reports').get()).docs, isEmpty);
    await tester.tap(find.byTooltip('Signaler cette fiche'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arnaque'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuer avec Google'));
    await tester.pumpAndSettle();
    final report = (await app.db.collection('reports').get()).docs.single;
    expect(report['profileUid'], 'awa');
    expect(report['reason'], 'Arnaque');
    expect(find.textContaining('signalement a été envoyé'), findsOneWidget);
  });
}
