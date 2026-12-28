import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/main.dart';
import 'package:talents_local/services/app_version.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/favorites.dart';
import 'package:talents_local/services/moderation_service.dart';
import 'package:talents_local/services/photos.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/services/zone.dart';

/// Essai sans projet Firebase : tout passe par les émulateurs du PC, que
/// `essai-local.ps1` relie au téléphone par USB.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    // Valeurs fictives : un projet « demo- » n'existe pas chez Firebase.
    options: const FirebaseOptions(
      apiKey: 'demo',
      appId: '1:1:android:1',
      messagingSenderId: '1',
      projectId: 'demo-talents',
    ),
  );
  // Sans automaticHostMapping: false, 127.0.0.1 deviendrait 10.0.2.2, qui
  // n'existe que sur un appareil virtuel.
  const host = '127.0.0.1';
  await FirebaseAuth.instance
      .useAuthEmulator(host, 9099, automaticHostMapping: false);
  FirebaseFirestore.instance
      .useFirestoreEmulator(host, 8080, automaticHostMapping: false);
  final photos = Photos();
  final prefs = await SharedPreferences.getInstance();
  final profiles = ProfileService(photos: photos);
  // --dart-define=GOOGLE=fredev.cd@gmail.com pour essayer l'administration.
  const google =
      String.fromEnvironment('GOOGLE', defaultValue: 'client@example.com');
  runApp(MyApp(
    // Le vrai choix de compte exige un projet Firebase : ici, un faux client.
    auth: AuthService(
      googleIdToken: () async => '{"sub":"$google",'
          '"email":"$google","email_verified":true,'
          '"name":"Client Essai"}',
    ),
    photos: photos,
    profiles: profiles,
    moderation: ModerationService(profiles: profiles),
    favorites: Favorites(prefs),
    blocked: Blocked(prefs),
    language: Language(prefs),
    zone: Zone(prefs, await phoneCountry()),
    // --dart-define=BUILD=1 pour essayer la barre de mise à jour.
    version: const AppVersion(build: int.fromEnvironment('BUILD')),
  ));
}
