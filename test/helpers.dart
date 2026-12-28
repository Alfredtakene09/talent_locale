import 'dart:convert';
import 'dart:typed_data';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/main.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/services/app_version.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/favorites.dart';
import 'package:talents_local/services/moderation_service.dart';
import 'package:talents_local/services/photos.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/services/zone.dart';

final onePixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

/// Photos gardées en mémoire. [failOn] : chemin dont l'envoi échoue.
class FakePhotos implements Photos {
  final stored = <String>{};
  List<Uint8List> picked = [onePixel];
  bool Function(String path) failOn = (_) => false;

  @override
  Future<List<Uint8List>> pick(int limit) async => picked.take(limit).toList();

  @override
  Future<void> upload(String path, Uint8List bytes) async {
    if (failOn(path)) {
      throw FirebaseException(plugin: 'cloud_firestore', code: 'timeout');
    }
    stored.add(path);
  }

  @override
  Future<void> delete(String path) async => stored.remove(path);

  @override
  Future<void> deleteAll(String uid) async =>
      stored.removeWhere((path) => path.startsWith('profiles/$uid/'));

  @override
  ImageProvider image(String path, {int? width}) => MemoryImage(onePixel);
}

Profile sampleProfile(
  String uid, {
  String name = 'Awa',
  String headline = 'Couturière',
  String category = 'Couture et mode',
  String country = 'TD',
  String province = "N'Djamena",
  String city = "N'Djamena",
  String? photoPath,
  String? whatsapp = '+23566000000',
  String? phone,
  String? email,
  bool visible = true,
  DateTime? updatedAt,
}) =>
    Profile(
      uid: uid,
      name: name,
      headline: headline,
      category: category,
      country: country,
      province: province,
      city: city,
      bio: 'Travail soigné, sur commande.',
      photoPath: photoPath,
      whatsapp: whatsapp,
      phone: phone,
      email: email,
      visible: visible,
      updatedAt: updatedAt ?? DateTime(2026),
    );

/// L'app entière, avec de faux services.
class TestApp {
  TestApp() {
    SharedPreferences.setMockInitialValues({'language': 'fr'});
  }

  final db = FakeFirebaseFirestore();
  final photos = FakePhotos();
  final opened = <Uri>[];
  final shared = <String>[];
  final sharedImages = <Uint8List>[];
  bool canOpen = true;
  String phoneCountry = 'TD';
  int build = 0;
  bool fromPlay = false;
  int reviewsAsked = 0;
  String? googleToken = 'jeton';
  late final profiles = ProfileService(photos: photos, firestore: db);
  late final moderation = ModerationService(profiles: profiles, firestore: db);

  /// Le compte peut publier, comme après l'écran des règles.
  Future<void> accept(String uid) => profiles.acceptTerms(uid);

  Future<void> pump(WidgetTester tester, {MockFirebaseAuth? auth}) async {
    // Taille d'un téléphone courant, sauf si le test en choisit une autre.
    if (tester.view.physicalSize == const Size(2400, 1800)) {
      tester.view.physicalSize = const Size(412 * 3, 915 * 3);
      addTearDown(tester.view.resetPhysicalSize);
    }
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(MyApp(
      favorites: Favorites(prefs),
      blocked: Blocked(prefs),
      moderation: moderation,
      language: Language(prefs),
      zone: Zone(prefs, phoneCountry),
      version: AppVersion(build: build, fromPlay: fromPlay, firestore: db),
      askReview: () async => reviewsAsked++,
      shareText: (text, {image}) async {
        shared.add(text);
        if (image != null) sharedImages.add(image);
      },
      auth: AuthService(
        auth: auth ?? MockFirebaseAuth(),
        googleIdToken: () async => googleToken,
      ),
      photos: photos,
      profiles: profiles,
      openLink: (uri) async {
        opened.add(uri);
        return canOpen;
      },
    ));
    await tester.pumpAndSettle();
  }
}

MockFirebaseAuth signedInAs(String uid) => MockFirebaseAuth(
    signedIn: true, mockUser: MockUser(uid: uid, email: 'awa@example.com'));

MockUser googleUser(String uid, {String? email}) => MockUser(
      uid: uid,
      email: email ?? '$uid@example.com',
      providerData: [
        // ignore: invalid_use_of_protected_member, seul constructeur utilisable
        UserInfo.fromJson({
          'uid': uid,
          'email': email ?? '$uid@example.com',
          'displayName': 'Ben Google',
          'isAnonymous': false,
          'isEmailVerified': true,
          'providerId': 'google.com',
        }),
      ],
    );
