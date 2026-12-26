import 'package:firebase_core/firebase_core.dart';

// Identifiants publics de l'app Android, visibles dans toute app Firebase : la
// protection vient de firestore.rules et storage.rules.
const firebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyDSSb1Ri4FwRmyApe-wLudPRBXhrjRG7nU',
  appId: '1:235456388774:android:b5eb26b180e4c4e7fc9e67',
  messagingSenderId: '235456388774',
  projectId: 'talent-local-3ea09',
  storageBucket: 'talent-local-3ea09.firebasestorage.app',
);

/// Client Web du projet : Google crée le jeton de connexion pour lui.
const googleServerClientId =
    '235456388774-c7r04nlbeu82dt9vck58v86abg85tjud.apps.googleusercontent.com';
