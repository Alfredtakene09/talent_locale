import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth;

  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<void> signUp(String email, String password) => _auth
      .createUserWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() => _auth.signOut();

  /// Exigé par Firebase avant une suppression de compte.
  Future<void> confirmPassword(String password) {
    final user = _auth.currentUser!;
    return user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: user.email!, password: password),
    );
  }

  Future<void> deleteAccount() => _auth.currentUser!.delete();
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
    'too-many-requests' => 'Trop de tentatives. Réessayez plus tard.',
    _ => 'Une erreur est survenue. Réessayez.',
  };
}
