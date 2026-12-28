import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/moderation.dart';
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
import 'package:talents_local/widgets/publish_gate.dart';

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
            leading: const MenuButton(), title: Text(context.tr('Mon talent'))),
        body: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.star_outline,
            text: context.tr('Faites connaître votre talent.\n\n'
                'Créez votre fiche, publiez vos photos, vos vidéos et vos '
                'activités. Les visiteurs vous contactent directement.'),
            action: Column(children: [
              FilledButton(
                onPressed: () => _open(context, signUp: true),
                child: Text(context.tr('Promouvoir mon talent')),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => _open(context, signUp: false),
                child: Text(context.tr('J\'ai déjà un compte')),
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
  late final _sanction = _service.sanction(widget.uid);

  Future<void> _publish(Widget screen) async {
    if (!await readyToPublish(context) || !mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    try {
      await action();
      if (mounted) showMessage(context, done);
    } catch (e) {
      debugPrint('Action impossible : $e');
      if (mounted) {
        showMessage(
            context,
            context.tr(
                'Action impossible. Vérifiez votre connexion, puis réessayez.'));
      }
    }
  }

  Future<void> _toggleVisible(Profile profile) async {
    if (!profile.visible && !await readyToPublish(context, toShow: true)) {
      return;
    }
    if (!mounted) return;
    final done = profile.visible
        ? context.tr('Fiche masquée.')
        : context.tr('Fiche de nouveau visible.');
    if (profile.visible &&
        !await confirm(
            context,
            context.tr('Masquer votre fiche ?'),
            context.tr(
                'Elle disparaîtra de l\'annuaire. Vous pourrez la réafficher à '
                'tout moment.'),
            action: context.tr('Masquer'))) {
      return;
    }
    await _run(
      () => _service.setVisible(widget.uid, !profile.visible),
      done,
    );
  }

  Future<void> _setAvailability(Availability availability) async {
    final done = context.tr('Disponibilité mise à jour.');
    if (!await readyToPublish(context)) return;
    await _run(() => _service.setAvailability(widget.uid, availability), done);
  }

  Future<void> _deletePost(Post post) async {
    final done = context.tr('Activité supprimée.');
    if (await confirm(context, context.tr('Supprimer cette activité ?'),
        context.tr('Ses photos seront supprimées aussi. C\'est définitif.'),
        action: context.tr('Supprimer'))) {
      await _run(() => _service.deletePost(widget.uid, post), done);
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
              title: Text(context.tr('Mon talent')),
              actions: [
                PopupMenuButton<VoidCallback>(
                  tooltip: context.tr('Compte'),
                  onSelected: (action) => action(),
                  itemBuilder: (_) => [
                    if (profile != null)
                      PopupMenuItem(
                        value: () => _toggleVisible(profile),
                        child: Text(profile.visible
                            ? context.tr('Masquer ma fiche')
                            : context.tr('Afficher ma fiche')),
                      ),
                    PopupMenuItem(
                      value: () => context.read<AuthService>().signOut(),
                      child: Text(context.tr('Se déconnecter')),
                    ),
                    PopupMenuItem(
                      value: () => showDialog<void>(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) => _DeleteAccountDialog(widget.uid),
                      ),
                      child: Text(context.tr('Supprimer mon compte')),
                    ),
                  ],
                ),
              ],
            ),
            body: _body(snapshot),
          );
        },
      );

  Widget _notices() => Column(children: [
        const _ConfirmEmail(),
        StreamBuilder<Sanction?>(
          stream: _sanction,
          builder: (context, snapshot) => switch (snapshot.data) {
            null => const SizedBox.shrink(),
            final sanction => SanctionTile(
                sanction,
                help: switch (sanction.status) {
                  SanctionStatus.warned => null,
                  SanctionStatus.hidden => context.tr(
                      'Corrigez votre fiche, puis écrivez à {} pour la réafficher.',
                      [adminEmail]),
                  SanctionStatus.banned => context.tr(
                      'Pour contester une décision, écrivez à {}.',
                      [adminEmail]),
                },
              ),
          },
        ),
      ]);

  Widget _body(AsyncSnapshot<Profile?> snapshot) {
    if (snapshot.hasError) {
      return EmptyState(
        icon: Icons.cloud_off_outlined,
        text: context.tr('Impossible de charger votre fiche.'),
      );
    }
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    final profile = snapshot.data;
    if (profile == null) {
      return ListView(children: [
        _notices(),
        EmptyState(
          icon: Icons.badge_outlined,
          text: context.tr(
              'Votre compte est prêt.\nCréez votre fiche pour apparaître dans '
              'l\'annuaire.'),
          action: FilledButton(
            onPressed: () => _publish(EditProfileScreen(uid: widget.uid)),
            child: Text(context.tr('Créer ma fiche')),
          ),
        ),
      ]);
    }
    final colors = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        _notices(),
        if (!profile.visible)
          ListTile(
            tileColor: colors.errorContainer,
            textColor: colors.onErrorContainer,
            iconColor: colors.onErrorContainer,
            leading: const Icon(Icons.visibility_off_outlined),
            title: Text(context.tr('Votre fiche est masquée')),
            trailing: TextButton(
              onPressed: () => _toggleVisible(profile),
              child: Text(context.tr('Afficher')),
            ),
          ),
        ProfileDetails(
          profile,
          onDeletePost: _deletePost,
          actions: [
            const SizedBox(height: 16),
            Text(context.tr('Votre disponibilité'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
              for (final availability in Availability.values)
                ChoiceChip(
                  label: Text(availabilityName(context, availability)),
                  selected: profile.availability == availability,
                  onSelected: (_) => _setAvailability(availability),
                ),
            ]),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _publish(CreatePostScreen(uid: widget.uid)),
              icon: const Icon(Icons.add),
              label: Text(context.tr('Publier une activité')),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _publish(
                  EditProfileScreen(uid: widget.uid, profile: profile)),
              icon: const Icon(Icons.edit_outlined),
              label: Text(context.tr('Modifier ma fiche')),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => chooseShare(context, profile),
              icon: const Icon(Icons.share_outlined),
              label: Text(context.tr('Partager ma fiche')),
            ),
          ],
        ),
      ],
    );
  }
}

/// Adresse à confirmer. Disparaît dès qu'elle l'est.
class _ConfirmEmail extends StatefulWidget {
  const _ConfirmEmail();

  @override
  State<_ConfirmEmail> createState() => _ConfirmEmailState();
}

class _ConfirmEmailState extends State<_ConfirmEmail> {
  late final _auth = context.read<AuthService>();
  bool _busy = false;

  Future<void> _run(Future<String> Function() action) async {
    setState(() => _busy = true);
    try {
      final message = await action();
      if (mounted) showMessage(context, message);
    } on FirebaseAuthException catch (e) {
      if (mounted) showMessage(context, context.tr(authErrorMessage(e)));
    } catch (e) {
      debugPrint('Confirmation impossible : $e');
      if (mounted) {
        showMessage(context, context.tr('Une erreur est survenue. Réessayez.'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_auth.isConfirmed) return const SizedBox.shrink();
    final language = Localizations.localeOf(context).languageCode;
    final confirmed = context.tr('Merci, votre adresse est confirmée.');
    final waiting = context
        .tr('Adresse pas encore confirmée. Ouvrez le lien reçu par e-mail.');
    final sent = context
        .tr('E-mail envoyé. Regardez aussi dans les courriers indésirables.');
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(context.tr('Confirmez votre adresse e-mail'),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(context.tr(
              'Ouvrez le lien envoyé à {}, puis revenez ici. C\'est nécessaire pour publier.',
              [_auth.currentUser?.email ?? ''])),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _busy
                ? null
                : () => _run(() async =>
                    await _auth.checkConfirmation() ? confirmed : waiting),
            child: Text(context.tr('J\'ai confirmé')),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => _run(() async {
                      await _auth.sendConfirmation(language);
                      return sent;
                    }),
            child: Text(context.tr('Renvoyer l\'e-mail')),
          ),
        ]),
      ),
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
      setState(() => _error = context.tr('Mot de passe requis'));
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
      if (!mounted) return;
      _error = context.tr(authErrorMessage(e));
    } catch (e) {
      debugPrint('Suppression incomplète : $e');
      if (!mounted) return;
      _error = context.tr('Suppression incomplète. Réessayez.');
    }
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(context.tr('Supprimer mon compte ?')),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(
                context.tr('Votre fiche, vos photos, vos activités et vos avis '
                    'seront supprimés définitivement.')),
            const SizedBox(height: 16),
            if (_google)
              Text(
                _error ??
                    context
                        .tr('Google vous demandera de confirmer votre compte.'),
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
                    labelText: context.tr('Votre mot de passe'),
                    errorText: _error),
              ),
          ]),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(context.tr('Annuler')),
          ),
          FilledButton(
            onPressed: _busy ? null : _delete,
            child: Text(
                _busy ? context.tr('Suppression…') : context.tr('Supprimer')),
          ),
        ],
      );
}
