import 'dart:typed_data';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talents_local/services/photos.dart';

import 'helpers.dart';

void main() {
  testWidgets('photo envoyée puis affichée, absente signalée', (tester) async {
    final photos = Photos(firestore: FakeFirebaseFirestore());
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      Future<Object?> load(String path) async {
        Object? error;
        await precacheImage(photos.image(path, width: 100),
            tester.element(find.byType(SizedBox)),
            onError: (e, _) => error = e);
        return error;
      }

      const path = 'profiles/awa/photos/a1';
      expect(await load(path), isStateError);
      await photos.upload(path, onePixel);
      // L'échec précédent n'est pas gardé en mémoire.
      expect(await load(path), isNull);
    });
  });

  test('tout effacer : au-delà d\'un lot, sans toucher aux autres', () async {
    final db = FakeFirebaseFirestore();
    final photos = Photos(firestore: db);
    for (var i = 0; i < 25; i++) {
      await photos.upload('profiles/awa/photos/a$i', Uint8List(3));
    }
    await photos.upload('profiles/ben/photos/b1', Uint8List(3));
    await photos.deleteAll('awa');
    expect((await db.collection('profiles/awa/photos').get()).docs, isEmpty);
    expect(
        (await db.collection('profiles/ben/photos').get()).docs, hasLength(1));
  });
}
