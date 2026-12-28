import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/translations.dart';
import 'package:talents_local/widgets/app_menu.dart';
import 'package:talents_local/widgets/common.dart';

import 'helpers.dart';

final _literals = RegExp(r"""('(\\.|[^'\\])*'|"[^"]*")\s*""");

/// Textes français passés à tr(…), et messages d'erreur de connexion.
Set<String> _usedTexts() {
  final texts = {...talentCategories, ...provinces, ...reportReasons};
  void add(String source, RegExp start) {
    for (final call in start.allMatches(source)) {
      final text = StringBuffer();
      var at = call.end;
      while (true) {
        final literal = _literals.matchAsPrefix(source, at);
        if (literal == null) break;
        final quoted = literal[1]!;
        text.write(quoted
            .substring(1, quoted.length - 1)
            .replaceAll(r"\'", "'")
            .replaceAll(r'\n', '\n'));
        at = literal.end;
      }
      if (text.isNotEmpty) texts.add('$text');
    }
  }

  for (final file in Directory('lib').listSync(recursive: true)) {
    if (file is! File || !file.path.endsWith('.dart')) continue;
    final source = file.readAsStringSync();
    add(source, RegExp(r'\btr\(\s*'));
    if (file.path.endsWith('auth_service.dart')) {
      add(source.substring(source.indexOf('String authErrorMessage')),
          RegExp(r'=>\s*'));
    }
  }
  return texts;
}

void main() {
  late TestApp app;
  setUp(() => app = TestApp());

  Future<void> choose(WidgetTester tester, String language) async {
    await tester.tap(find.byIcon(Icons.language).hitTestable().first);
    await tester.pumpAndSettle();
    await tester
        .tap(find.widgetWithText(CheckedPopupMenuItem<String>, language));
    await tester.pumpAndSettle();
  }

  test('chaque texte est traduit, avec les mêmes valeurs à insérer', () {
    expect(_usedTexts().length, greaterThan(150));
    expect(_usedTexts().difference(translations.keys.toSet()), isEmpty);
    expect(translations.keys.toSet().difference(_usedTexts()), isEmpty,
        reason: 'traductions inutilisées');
    for (final MapEntry(key: french, value: (arabic, english))
        in translations.entries) {
      int slots(String text) => '{}'.allMatches(text).length;
      expect(slots(arabic), slots(french), reason: french);
      expect(slots(english), slots(french), reason: french);
      expect(arabic, isNotEmpty);
      expect(english, isNotEmpty);
    }
  });

  testWidgets('passer en arabe : droite à gauche, filtres, puis redémarrage',
      (tester) async {
    await app.profiles.saveProfile(sampleProfile('awa', name: 'Awa M.'));
    await app.profiles.saveProfile(
        sampleProfile('issa', name: 'Issa D.', category: 'Musique'));
    await app.pump(tester);
    await choose(tester, 'العربية');
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('Accueil'), findsNothing);
    expect(Directionality.of(tester.element(find.text('الرئيسية'))),
        TextDirection.rtl);

    // La fiche garde la catégorie en français ; seul l'affichage change.
    final music = find.widgetWithText(ChoiceChip, 'موسيقى');
    await tester.ensureVisible(music);
    await tester.tap(music);
    await tester.pumpAndSettle();
    expect(find.text('Issa D.'), findsOneWidget);
    expect(find.text('Awa M.'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await app.pump(tester);
    expect(find.text('الرئيسية'), findsOneWidget);
    await choose(tester, 'Français');
    expect(find.text('Accueil'), findsOneWidget);
  });

  testWidgets('premier lancement : langue du téléphone, sinon français',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    for (final (phone, home) in [
      (const Locale('en', 'US'), 'Home'),
      (const Locale('ar', 'TD'), 'الرئيسية'),
      (const Locale('de'), 'Accueil'),
    ]) {
      tester.platformDispatcher.localesTestValue = [phone];
      await tester.pumpWidget(const SizedBox());
      await app.pump(tester);
      expect(find.text(home), findsOneWidget);
    }
  });

  testWidgets('à propos : description et contacts', (tester) async {
    await app.pump(tester);
    await tester.tap(find.byTooltip('Menu').hitTestable());
    await tester.pumpAndSettle();
    final about = find.descendant(
        of: find.byType(AppMenu), matching: find.text('À propos'));
    await tester.ensureVisible(about);
    await tester.pumpAndSettle();
    await tester.tap(about);
    await tester.pumpAndSettle();
    expect(find.textContaining('annuaire des talents près de chez vous'),
        findsOneWidget);
    await tester.tap(find.text('fredev.cd@gmail.com'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+235 61 56 57 20'));
    await tester.pumpAndSettle();
    expect(
        app.opened.first.toString(), startsWith('mailto:fredev.cd@gmail.com'));
    expect(app.opened.last.toString(), 'tel:+23561565720');
  });

  testWidgets('arabe, petit écran et grand texte : rien ne déborde',
      (tester) async {
    tester.view.physicalSize = const Size(320, 560);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    SharedPreferences.setMockInitialValues({'language': 'ar'});
    await app.profiles.saveProfile(sampleProfile('awa',
        name: 'Awa M.', phone: '+23566000000', email: 'awa@example.com'));
    await app.pump(tester);
    await tester.tap(find.byTooltip('القائمة').hitTestable());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('حول التطبيق'), 80,
        scrollable: find
            .descendant(
                of: find.byType(AppMenu), matching: find.byType(Scrollable))
            .first);
    await tester.ensureVisible(find.text('حول التطبيق'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حول التطبيق'));
    await tester.pumpAndSettle();
    expect(find.text('fredev.cd@gmail.com'), findsOneWidget);
    expect(tester.getSize(find.byType(Image).last).width, 60);
    await tester.tap(find.text('إغلاق'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Awa M.'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Awa M.'));
    await tester.pumpAndSettle();
    expect(find.text('اتصال'), findsOneWidget);
    // Un texte français garde son sens de lecture dans l'app en arabe.
    expect(
        tester
            .widget<Text>(find.text('Travail soigné, sur commande.'))
            .textDirection,
        TextDirection.ltr);
    expect(tester.takeException(), isNull);
  });

  test('sens de lecture selon la première lettre', () {
    expect(directionOf('Bonjour مرحبا'), TextDirection.ltr);
    expect(directionOf('12 - مرحبا Bonjour'), TextDirection.rtl);
    expect(directionOf('123'), TextDirection.ltr);
  });
}
