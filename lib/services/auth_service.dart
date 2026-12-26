import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:talents_local/models/user.dart';

class AuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<void> signUp({
    required String email,
    required String password,
    required String username,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user!;
    try {
      // L'e-mail reste dans Firebase Auth : cette fiche est publique.
      await _firestore
          .collection('users')
          .doc(user.uid)
          .set(UserModel(uid: user.uid, username: username.trim()).toMap());
    } catch (_) {
      // Sinon l'e-mail resterait pris par un compte sans nom.
      await user.delete();
      rethrow;
    }
  }

  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() => _auth.signOut();

  Future<UserModel> getUser(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    return UserModel.fromMap({...?doc.data(), 'uid': uid});
  }
}

String authErrorMessage(FirebaseAuthException e) {
  return switch (e.code) {
    'invalid-credential' ||
    'user-not-found' ||
    'wrong-password' =>
      'E-mail ou mot de passe incorrect.',
    'email-already-in-use' => 'Un compte existe déjà avec cet e-mail.',
    'weak-password' => 'Mot de passe trop court (6 caractères minimum).',
    'invalid-email' => 'Adresse e-mail invalide.',
    'network-request-failed' => 'Pas de connexion Internet.',
    _ => 'Une erreur est survenue. Réessayez.',
  };
}
