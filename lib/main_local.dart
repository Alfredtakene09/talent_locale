import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:talents_local/main.dart';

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
  await FirebaseAuth.instance
      .useAuthEmulator('127.0.0.1', 9099, automaticHostMapping: false);
  FirebaseFirestore.instance
      .useFirestoreEmulator('127.0.0.1', 8080, automaticHostMapping: false);
  runApp(const MyApp());
}
