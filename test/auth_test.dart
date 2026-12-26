import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talents_local/services/auth_service.dart';

void main() {
  test('erreurs en français', () {
    String msg(String code) =>
        authErrorMessage(FirebaseAuthException(code: code));
    expect(msg('invalid-credential'), 'E-mail ou mot de passe incorrect.');
    expect(
        msg('email-already-in-use'), 'Un compte existe déjà avec cet e-mail.');
    expect(msg('weak-password'),
        'Mot de passe trop court (6 caractères minimum).');
    expect(msg('invalid-email'), 'Adresse e-mail invalide.');
    expect(msg('network-request-failed'), 'Pas de connexion Internet.');
    expect(msg('autre'), 'Une erreur est survenue. Réessayez.');
  });
}
