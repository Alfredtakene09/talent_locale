import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/widgets/forms.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.signUp});
  final bool signUp;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late bool _isSignUp = widget.signUp;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  /// Exécute [action] bouton désactivé ; renvoie true si elle a réussi.
  Future<bool> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
      return true;
    } on FirebaseAuthException catch (e) {
      if (mounted) showMessage(context, context.tr(authErrorMessage(e)));
    } catch (e) {
      debugPrint('Connexion impossible : $e');
      if (mounted) {
        showMessage(context, context.tr('Une erreur est survenue. Réessayez.'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    return false;
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    final auth = context.read<AuthService>();
    final language = Localizations.localeOf(context).languageCode;
    final success = await _run(() async {
      if (!_isSignUp) return auth.signIn(_email.text, _password.text);
      await auth.signUp(_email.text, _password.text);
      try {
        await auth.sendConfirmation(language);
      } catch (e) {
        // Le compte existe : « Mon talent » propose de renvoyer l'e-mail.
        debugPrint('E-mail de confirmation non envoyé : $e');
      }
    });
    if (success) _close();
  }

  Future<void> _google() async {
    final auth = context.read<AuthService>();
    var signedIn = false;
    await _run(() async => signedIn = await auth.signInWithGoogle());
    if (signedIn) _close();
  }

  void _close() {
    // L'utilisateur a pu faire Retour entre-temps.
    if (mounted && ModalRoute.of(context)!.isCurrent) Navigator.pop(context);
  }

  Future<void> _resetPassword() async {
    if (_email.text.trim().isEmpty) {
      showMessage(context, context.tr('Saisissez d\'abord votre e-mail.'));
      return;
    }
    final auth = context.read<AuthService>();
    final success = await _run(() async {
      try {
        await auth.sendPasswordReset(_email.text);
      } on FirebaseAuthException catch (e) {
        // Ne pas révéler si un compte existe.
        if (e.code != 'user-not-found') rethrow;
      }
    });
    if (success && mounted) {
      showMessage(
          context, context.tr('Si un compte existe, un e-mail a été envoyé.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormPage(
      title: _isSignUp ? context.tr('Inscription') : context.tr('Connexion'),
      formKey: _formKey,
      children: [
        if (_isSignUp)
          Text(context
              .tr('Votre e-mail de connexion reste privé. Vous choisirez '
                  'ensuite les coordonnées à afficher sur votre fiche.')),
        OutlinedButton.icon(
          onPressed: _busy ? null : _google,
          icon: const Icon(Icons.account_circle_outlined),
          label: Text(context.tr('Continuer avec Google')),
        ),
        Text(context.tr('ou avec votre e-mail'), textAlign: TextAlign.center),
        TextFormField(
          controller: _email,
          decoration: InputDecoration(labelText: context.tr('E-mail')),
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          validator: (value) =>
              (value ?? '').trim().isEmpty ? context.tr('E-mail requis') : null,
        ),
        TextFormField(
          controller: _password,
          decoration: InputDecoration(
            labelText: context.tr('Mot de passe'),
            helperText: _isSignUp ? context.tr('6 caractères minimum') : null,
          ),
          obscureText: true,
          autofillHints: [
            _isSignUp ? AutofillHints.newPassword : AutofillHints.password,
          ],
          validator: (value) =>
              (value ?? '').isEmpty ? context.tr('Mot de passe requis') : null,
          onFieldSubmitted: (_) => _submit(),
        ),
        SubmitButton(
          label: _isSignUp
              ? context.tr('Créer mon compte')
              : context.tr('Se connecter'),
          progress: context.tr('Un instant…'),
          busy: _busy,
          onPressed: _submit,
        ),
        TextButton(
          onPressed:
              _busy ? null : () => setState(() => _isSignUp = !_isSignUp),
          child: Text(_isSignUp
              ? context.tr('J\'ai déjà un compte')
              : context.tr('Créer un compte')),
        ),
        if (!_isSignUp)
          TextButton(
            onPressed: _busy ? null : _resetPassword,
            child: Text(context.tr('Mot de passe oublié ?')),
          ),
      ],
    );
  }
}
