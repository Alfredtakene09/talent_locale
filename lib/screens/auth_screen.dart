import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/services/auth_service.dart';

/// Renvoie true si l'utilisateur est connecté, après connexion si besoin.
Future<bool> requireSignIn(BuildContext context) async {
  if (context.read<AuthService>().currentUser != null) return true;
  final signedIn = await Navigator.push<bool>(
    context,
    MaterialPageRoute(builder: (_) => const AuthScreen()),
  );
  return signedIn ?? false;
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _usernameController = TextEditingController();
  bool _isSignUp = false;
  bool _busy = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// Exécute [action] bouton désactivé ; renvoie true si elle a réussi.
  Future<bool> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
      return true;
    } on FirebaseAuthException catch (e) {
      if (mounted) _showMessage(authErrorMessage(e));
    } catch (_) {
      if (mounted) _showMessage('Une erreur est survenue. Réessayez.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    return false;
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    final auth = context.read<AuthService>();
    final success = await _run(
      () => _isSignUp
          ? auth.signUp(
              email: _emailController.text,
              password: _passwordController.text,
              username: _usernameController.text,
            )
          : auth.signIn(_emailController.text, _passwordController.text),
    );
    // L'utilisateur a pu faire Retour entre-temps.
    if (success && mounted && ModalRoute.of(context)!.isCurrent) {
      Navigator.pop(context, true);
    }
  }

  Future<void> _resetPassword() async {
    if (_emailController.text.trim().isEmpty) {
      _showMessage('Saisissez d\'abord votre e-mail.');
      return;
    }
    final auth = context.read<AuthService>();
    final success = await _run(() async {
      try {
        await auth.sendPasswordReset(_emailController.text);
      } on FirebaseAuthException catch (e) {
        // Ne pas révéler si un compte existe.
        if (e.code != 'user-not-found') rethrow;
      }
    });
    if (success && mounted) {
      _showMessage('Si un compte existe, un e-mail a été envoyé.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isSignUp ? 'Inscription' : 'Connexion')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_isSignUp)
                TextFormField(
                  controller: _usernameController,
                  decoration: const InputDecoration(labelText: 'Nom affiché'),
                  validator: (value) {
                    final length = (value ?? '').trim().length;
                    return length < 2 || length > 50
                        ? 'Entre 2 et 50 caractères'
                        : null;
                  },
                ),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'E-mail'),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: (value) =>
                    (value ?? '').trim().isEmpty ? 'E-mail requis' : null,
              ),
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: 'Mot de passe'),
                obscureText: true,
                autofillHints: [
                  _isSignUp
                      ? AutofillHints.newPassword
                      : AutofillHints.password,
                ],
                validator: (value) =>
                    (value ?? '').isEmpty ? 'Mot de passe requis' : null,
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _busy ? null : _submit,
                child: Text(_isSignUp ? 'Créer mon compte' : 'Se connecter'),
              ),
              TextButton(
                onPressed:
                    _busy ? null : () => setState(() => _isSignUp = !_isSignUp),
                child: Text(
                    _isSignUp ? 'J\'ai déjà un compte' : 'Créer un compte'),
              ),
              if (!_isSignUp)
                TextButton(
                  onPressed: _busy ? null : _resetPassword,
                  child: const Text('Mot de passe oublié ?'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
