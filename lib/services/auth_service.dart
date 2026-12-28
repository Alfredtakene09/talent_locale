import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:talents_local/firebase_options.dart';

/// Seul administrateur, avec son compte Google. Même adresse dans
/// firestore.rules, qui décide vraiment.
const adminEmail = 'fredev.cd@gmail.com';

/// Fait choisir un compte Google ; null si la personne annule.
typedef GoogleIdToken = Future<String?> Function();

Future<void>? _googleReady;

Future<String?> _googleIdToken() async {
  try {
    await (_googleReady ??=
        GoogleSignIn.instance.initialize(serverClientId: googleServerClientId));
    final account = await GoogleSignIn.instance.authenticate();
    return account.authentication.idToken;
  } on GoogleSignInException catch (e) {
    if (e.code == GoogleSignInExceptionCode.canceled) return null;
    rethrow;
  }
}

class AuthService {
  final FirebaseAuth _auth;
  final GoogleIdToken _idToken;

  AuthService(
      {FirebaseAuth? auth, GoogleIdToken googleIdToken = _googleIdToken})
      : _auth = auth ?? FirebaseAuth.instance,
        _idToken = googleIdToken;

  User? get currentUser => _auth.currentUser;

  UserInfo? get _google => _auth.currentUser?.providerData
      .where((info) => info.providerId == 'google.com')
      .firstOrNull;

  bool get hasGoogle => _google != null;

  String? get googleName => _google?.displayName;

  bool get isAdmin => _google?.email == adminEmail;

  /// L'adresse appartient bien à cette personne : Google l'a déjà vérifié.
  bool get isConfirmed =>
      hasGoogle || (_auth.currentUser?.emailVerified ?? false);

  Future<void> sendConfirmation(String language) async {
    await _auth.setLanguageCode(language);
    await _auth.currentUser!.sendEmailVerification();
  }

  /// À appeler après un clic sur le lien reçu par e-mail.
  Future<bool> checkConfirmation() async {
    await _auth.currentUser!.reload();
    // Les règles de sécurité lisent la confirmation dans le jeton.
    if (isConfirmed) await _auth.currentUser!.getIdToken(true);
    return isConfirmed;
  }

  Future<OAuthCredential?> _googleCredential() async {
    final token = await _idToken();
    return token == null ? null : GoogleAuthProvider.credential(idToken: token);
  }

  /// false si la personne annule. Une personne déjà connectée par e-mail garde
  /// son compte et sa fiche : Google s'y ajoute.
  Future<bool> signInWithGoogle() async {
    final credential = await _googleCredential();
    if (credential == null) return false;
    final user = _auth.currentUser;
    if (user == null) {
      await _auth.signInWithCredential(credential);
    } else {
      await user.linkWithCredential(credential);
      // Les règles de sécurité lisent Google dans le jeton.
      await user.getIdToken(true);
    }
    return true;
  }

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<void> signUp(String email, String password) => _auth
      .createUserWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() => _auth.signOut();

  /// Exigé par Firebase avant une suppression de compte : Google s'il est lié,
  /// sinon [password]. false si la personne annule.
  Future<bool> confirmIdentity(String password) async {
    final user = _auth.currentUser!;
    final credential = hasGoogle
        ? await _googleCredential()
        : EmailAuthProvider.credential(email: user.email!, password: password);
    if (credential == null) return false;
    await user.reauthenticateWithCredential(credential);
    return true;
  }

  Future<void> deleteAccount() => _auth.currentUser!.delete();
}

String authErrorMessage(FirebaseAuthException e) {
  return switch (e.code) {
    'invalid-credential' ||
    'user-not-found' ||
    'wrong-password' =>
      'E-mail ou mot de passe incorrect.',
    'email-already-in-use' ||
    'account-exists-with-different-credential' =>
      'Un compte existe déjà avec cet e-mail.',
    'credential-already-in-use' =>
      'Ce compte Google est déjà utilisé. Déconnectez-vous d\'abord, puis '
          'réessayez.',
    'user-mismatch' => 'Ce n\'est pas le compte Google de cette fiche.',
    'weak-password' => 'Mot de passe trop court (6 caractères minimum).',
    'invalid-email' => 'Adresse e-mail invalide.',
    'network-request-failed' => 'Pas de connexion Internet.',
    'too-many-requests' => 'Trop de tentatives. Réessayez plus tard.',
    _ => 'Une erreur est survenue. Réessayez.',
  };
}
