import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talents_local/main.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/favorites.dart';
import 'package:talents_local/services/photos.dart';
import 'package:talents_local/services/profile_service.dart';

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
      storageBucket: 'demo-talents.appspot.com',
    ),
  );
  // Sans automaticHostMapping: false, 127.0.0.1 deviendrait 10.0.2.2, qui
  // n'existe que sur un appareil virtuel.
  const host = '127.0.0.1';
  await FirebaseAuth.instance
      .useAuthEmulator(host, 9099, automaticHostMapping: false);
  FirebaseFirestore.instance
      .useFirestoreEmulator(host, 8080, automaticHostMapping: false);
  await FirebaseStorage.instance
      .useStorageEmulator(host, 9199, automaticHostMapping: false);
  final photos = Photos(host: 'http://$host:9199');
  runApp(MyApp(
    // Le vrai choix de compte exige un projet Firebase : ici, un faux client.
    auth: AuthService(
      googleIdToken: () async => '{"sub":"client-essai",'
          '"email":"client@example.com","email_verified":true,'
          '"name":"Client Essai"}',
    ),
    photos: photos,
    profiles: ProfileService(photos: photos),
    favorites: Favorites(await SharedPreferences.getInstance()),
  ));
}
