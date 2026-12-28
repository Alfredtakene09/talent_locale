import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:talents_local/models/post.dart';
import 'package:talents_local/models/profile.dart';

import 'helpers.dart';

void main() {
  final awa = sampleProfile('awa',
      name: 'Awa', headline: 'Couturière', updatedAt: DateTime(2026, 1, 1));
  final issa = sampleProfile('issa',
      name: 'Issa',
      headline: 'Guitariste',
      category: 'Musique',
      province: 'Logone Occidental',
      city: 'Moundou',
      updatedAt: DateTime(2026, 2, 1));
  final eli = sampleProfile('eli',
      name: 'Éli',
      headline: 'Chanteur',
      category: 'Musique',
      updatedAt: DateTime(2026, 1, 15));
  final all = [awa, issa, eli];
  List<String> ids(List<Profile> list) => [for (final p in list) p.uid];

  test('filtres combinés', () {
    expect(ids(filterProfiles(all, category: 'Musique')), ['issa', 'eli']);
    expect(
        ids(filterProfiles(all,
            category: 'Musique', province: 'Logone Occidental')),
        ['issa']);
  });

  test('recherche sans accents ni majuscules, sur plusieurs champs', () {
    expect(ids(filterProfiles(all, query: 'COUTURIERE')), ['awa']);
    expect(ids(filterProfiles(all, query: ' moundou ')), ['issa']);
    expect(ids(filterProfiles(all, query: 'eli')), ['eli']);
    expect(ids(filterProfiles(all, query: 'issa guitariste')), ['issa']);
  });

  test('tri : actifs récemment, ou nom sans tenir compte des accents', () {
    expect(ids(filterProfiles(all)), ['issa', 'eli', 'awa']);
    expect(ids(filterProfiles(all, sort: ProfileSort.name)),
        ['awa', 'eli', 'issa']);
  });

  test('initiales', () {
    expect(sampleProfile('x', name: 'Awa Mahamat Ali').initials, 'AM');
    expect(sampleProfile('x', name: 'awa').initials, 'A');
  });

  test('date en attente du serveur : lue comme maintenant', () {
    final post = Post.fromMap('p', {'text': 'Bonjour', 'createdAt': null});
    expect(DateTime.now().difference(post.createdAt).inSeconds, lessThan(5));
    expect(post.photoPaths, isEmpty);
  });

  test('listes identiques dans les règles de sécurité', () {
    final rules = File('firestore.rules').readAsStringSync();
    List<String> listOf(String function) {
      final body = RegExp('function $function\\(\\) \\{\\s*return \\[(.*?)\\];',
              dotAll: true)
          .firstMatch(rules)!
          .group(1)!;
      return [
        for (final m in RegExp('"([^"]+)"').allMatches(body)) m.group(1)!
      ];
    }

    expect(listOf('categories'), talentCategories);
    expect(listOf('provinces'), provinces);
    expect(listOf('reportReasons'), reportReasons);
    expect(talentCategories, hasLength(13));
    expect(provinces, hasLength(23));
  });

  test('initiales : lettres seulement', () {
    String initials(String name) =>
        Profile.fromMap('x', {'name': name}).initials;
    expect(initials('Awa Mahamat'), 'AM');
    expect(initials('Issa (exemple)'), 'IE');
    expect(initials('  élodie - 23'), 'É');
    expect(initials('محمد علي'), 'مع');
    expect(initials('***'), '');
  });
}
