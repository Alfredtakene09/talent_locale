import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/models/post.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/screens/auth_screen.dart';
import 'package:talents_local/screens/create_post_screen.dart';
import 'package:talents_local/screens/edit_profile_screen.dart';
import 'package:talents_local/screens/profile_screen.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/widgets/app_menu.dart';
import 'package:talents_local/widgets/common.dart';

/// L'espace du talent : inscription, puis gestion de sa fiche.
class MyTalentScreen extends StatefulWidget {
  const MyTalentScreen({super.key});

  @override
  State<MyTalentScreen> createState() => _MyTalentScreenState();
}

class _MyTalentScreenState extends State<MyTalentScreen> {
  late final _user = context.read<AuthService>().authStateChanges;

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: _user,
        builder: (context, snapshot) {
          final uid = snapshot.data?.uid;
          return uid == null
              ? const _Welcome()
              : _MyProfile(uid, key: ValueKey(uid));
        },
      );
}

class _Welcome extends StatelessWidget {
  const _Welcome();

  void _open(BuildContext context, {required bool signUp}) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => AuthScreen(signUp: signUp)),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            leading: const MenuButton(), title: const Text('Mon talent')),
        body: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.star_outline,
            text: 'Faites connaître votre talent.\n\n'
                'Créez votre fiche, publiez vos photos, vos vidéos et vos '
                'activités. Les visiteurs vous contactent directement.',
            action: Column(children: [
              FilledButton(
                onPressed: () => _open(context, signUp: true),
                child: const Text('Promouvoir mon talent'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => _open(context, signUp: false),
                child: const Text('J\'ai déjà un compte'),
              ),
            ]),
          ),
        ),
      );
}

class _MyProfile extends StatefulWidget {
  const _MyProfile(this.uid, {super.key});
  final String uid;

  @override
  State<_MyProfile> createState() => _MyProfileState();
}

class _MyProfileState extends State<_MyProfile> {
  late final _service = context.read<ProfileService>();
  late final _profile = _service.profile(widget.uid);

  void _push(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  Future<void> _run(Future<void> Function() action, String done) async {
    try {
      await action();
      if (mounted) showMessage(context, done);
    } catch (e) {
      debugPrint('Action impossible : $e');
      if (mounted) {
        showMessage(context,
            'Action impossible. Vérifiez votre connexion, puis réessayez.');
      }
    }
  }

  Future<void> _toggleVisible(Profile profile) async {
    if (profile.visible &&
        !await confirm(
            context,
            'Masquer votre fiche ?',
            'Elle disparaîtra de l\'annuaire. Vous pourrez la réafficher à '
                'tout moment.',
            action: 'Masquer')) {
      return;
    }
    await _run(
      () => _service.setVisible(widget.uid, !profile.visible),
      profile.visible ? 'Fiche masquée.' : 'Fiche de nouveau visible.',
    );
  }

  Future<void> _deletePost(Post post) async {
    if (await confirm(context, 'Supprimer cette activité ?',
        'Ses photos seront supprimées aussi. C\'est définitif.',
        action: 'Supprimer')) {
      await _run(
          () => _service.deletePost(widget.uid, post), 'Activité supprimée.');
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<Profile?>(
        stream: _profile,
        builder: (context, snapshot) {
          final profile = snapshot.data;
          return Scaffold(
            appBar: AppBar(
              leading: const MenuButton(),
              title: const Text('Mon talent'),
              actions: [
                PopupMenuButton<VoidCallback>(
                  tooltip: 'Compte',
                  onSelected: (action) => action(),
                  itemBuilder: (_) => [
                    if (profile != null)
                      PopupMenuItem(
                        value: () => _toggleVisible(profile),
                        child: Text(profile.visible
                            ? 'Masquer ma fiche'
                            : 'Afficher ma fiche'),
                      ),
                    PopupMenuItem(
                      value: () => context.read<AuthService>().signOut(),
                      child: const Text('Se déconnecter'),
                    ),
                    PopupMenuItem(
                      value: () => showDialog<void>(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) => _DeleteAccountDialog(widget.uid),
                      ),
                      child: const Text('Supprimer mon compte'),
                    ),
                  ],
                ),
              ],
            ),
            body: _body(snapshot),
          );
        },
      );

  Widget _body(AsyncSnapshot<Profile?> snapshot) {
    if (snapshot.hasError) {
      return const EmptyState(
        icon: Icons.cloud_off_outlined,
        text: 'Impossible de charger votre fiche.',
      );
    }
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    final profile = snapshot.data;
    if (profile == null) {
      return EmptyState(
        icon: Icons.badge_outlined,
        text: 'Votre compte est prêt.\nCréez votre fiche pour apparaître dans '
            'l\'annuaire.',
        action: FilledButton(
          onPressed: () => _push(EditProfileScreen(uid: widget.uid)),
          child: const Text('Créer ma fiche'),
        ),
      );
    }
    final colors = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        if (!profile.visible)
          ListTile(
            tileColor: colors.errorContainer,
            textColor: colors.onErrorContainer,
            iconColor: colors.onErrorContainer,
            leading: const Icon(Icons.visibility_off_outlined),
            title: const Text('Votre fiche est masquée'),
            trailing: TextButton(
              onPressed: () => _toggleVisible(profile),
              child: const Text('Afficher'),
            ),
          ),
        ProfileDetails(
          profile,
          onDeletePost: _deletePost,
          actions: [
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _push(CreatePostScreen(uid: widget.uid)),
              icon: const Icon(Icons.add),
              label: const Text('Publier une activité'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () =>
                  _push(EditProfileScreen(uid: widget.uid, profile: profile)),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Modifier ma fiche'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => shareProfile(context, profile),
              icon: const Icon(Icons.share_outlined),
              label: const Text('Partager ma fiche'),
            ),
          ],
        ),
      ],
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog(this.uid);
  final String uid;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  late final _google = context.read<AuthService>().hasGoogle;
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (!_google && _password.text.isEmpty) {
      setState(() => _error = 'Mot de passe requis');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = context.read<AuthService>();
    final profiles = context.read<ProfileService>();
    try {
      // D'abord l'identité : rien n'est effacé si elle n'est pas confirmée.
      if (!await auth.confirmIdentity(_password.text)) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      await profiles.deleteAll(widget.uid);
      await auth.deleteAccount();
      if (mounted) Navigator.pop(context);
      return;
    } on FirebaseAuthException catch (e) {
      _error = authErrorMessage(e);
    } catch (e) {
      debugPrint('Suppression incomplète : $e');
      _error = 'Suppression incomplète. Réessayez.';
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Supprimer mon compte ?'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Votre fiche, vos photos, vos activités et vos avis '
                'seront supprimés définitivement.'),
            const SizedBox(height: 16),
            if (_google)
              Text(
                _error ?? 'Google vous demandera de confirmer votre compte.',
                style: _error == null
                    ? null
                    : TextStyle(color: Theme.of(context).colorScheme.error),
              )
            else
              TextField(
                controller: _password,
                obscureText: true,
                enabled: !_busy,
                decoration: InputDecoration(
                    labelText: 'Votre mot de passe', errorText: _error),
              ),
          ]),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: _busy ? null : _delete,
            child: Text(_busy ? 'Suppression…' : 'Supprimer'),
          ),
        ],
      );
}
