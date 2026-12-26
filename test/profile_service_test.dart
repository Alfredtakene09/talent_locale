import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  late TestApp app;
  setUp(() => app = TestApp());

  Future<Map<String, dynamic>?> saved() async =>
      (await app.db.doc('profiles/awa').get()).data();

  test('fiche : champs vides absents, puis retirés à la modification',
      () async {
    await app.profiles.saveProfile(sampleProfile('awa', phone: '+23566000001'));
    var data = (await saved())!;
    expect(data.containsKey('email'), isFalse);
    expect(data['createdAt'], isA<Timestamp>());
    final createdAt = data['createdAt'];

    await app.profiles.saveProfile(sampleProfile('awa', name: 'Awa M.'));
    data = (await saved())!;
    expect(data['name'], 'Awa M.');
    expect(data.containsKey('phone'), isFalse);
    expect(data['createdAt'], createdAt);
  });

  test('nouvelle photo : l\'ancienne est effacée', () async {
    await app.profiles.saveProfile(sampleProfile('awa'), newPhoto: onePixel);
    final first = (await saved())!['photoPath'] as String;
    await app.profiles.saveProfile(sampleProfile('awa', photoPath: first),
        newPhoto: onePixel);
    final second = (await saved())!['photoPath'] as String;
    expect(second, isNot(first));
    expect(app.photos.stored, {second});
  });

  test('fiches masquées absentes de l\'annuaire', () async {
    await app.profiles.saveProfile(sampleProfile('awa'));
    await app.profiles.saveProfile(sampleProfile('ben'));
    await app.profiles.setVisible('ben', false);
    final list = await app.profiles.visibleProfiles().first;
    expect([for (final p in list) p.uid], ['awa']);
  });

  test('activité interrompue : ni activité ni photo orpheline', () async {
    await app.profiles.saveProfile(sampleProfile('awa'));
    app.photos.failOn = (path) => path.endsWith('-1.jpg');
    Future<void> publish() => app.profiles.addPost('awa',
        id: 'p1', text: 'Collection', photos: [onePixel, onePixel]);
    await expectLater(publish(), throwsA(isA<FirebaseException>()));
    expect(app.photos.stored, isEmpty);
    expect(await app.profiles.posts('awa').first, isEmpty);

    app.photos.failOn = (_) => false;
    await publish();
    await publish();
    final posts = await app.profiles.posts('awa').first;
    expect(posts, hasLength(1));
    expect(app.photos.stored, posts.single.photoPaths.toSet());
  });

  test('suppressions : activité avec ses photos, puis tout', () async {
    await app.profiles.saveProfile(sampleProfile('awa'), newPhoto: onePixel);
    for (final id in ['p1', 'p2']) {
      await app.profiles
          .addPost('awa', id: id, text: 'Collection', photos: [onePixel]);
    }
    final posts = await app.profiles.posts('awa').first;
    await app.profiles.deletePost('awa', posts.first);
    expect(app.photos.stored, hasLength(2));

    await app.profiles.deleteAll('awa');
    expect(app.photos.stored, isEmpty);
    expect(await saved(), isNull);
    expect(await app.profiles.posts('awa').first, isEmpty);
    await app.profiles.deleteAll('awa');
  });
}
