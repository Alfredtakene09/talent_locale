import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/moderation.dart';
import 'package:talents_local/screens/terms_screen.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/widgets/common.dart';

/// À appeler avant tout formulaire de publication : dit ce qui manque plutôt
/// que de laisser le serveur refuser. Mêmes conditions que canPublish dans
/// firestore.rules.
///
/// [toShow] : pour remettre une fiche dans l'annuaire.
Future<bool> readyToPublish(BuildContext context, {bool toShow = false}) async {
  final auth = context.read<AuthService>();
  final service = context.read<ProfileService>();
  final uid = auth.currentUser!.uid;
  if (!auth.isConfirmed) {
    showMessage(
        context, context.tr('Confirmez d\'abord votre adresse e-mail.'));
    return false;
  }
  try {
    final (account, sanction) = await service.status(uid);
    if (!context.mounted) return false;
    if (sanction?.status == SanctionStatus.banned) {
      showMessage(context, context.tr('Votre compte est banni.'));
      return false;
    }
    if (toShow && sanction?.status == SanctionStatus.hidden) {
      showMessage(context, sanctionTitle(context, SanctionStatus.hidden));
      return false;
    }
    if (account.closed) {
      showMessage(
          context,
          context.tr('La suppression de ce compte est commencée. Terminez-la '
              'dans « Mon talent », menu « Compte ».'));
      return false;
    }
    return account.acceptedTerms ||
        await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                    builder: (_) => const TermsScreen(accept: true))) ==
            true;
  } catch (e) {
    debugPrint('Compte illisible : $e');
    if (context.mounted) {
      showMessage(
          context,
          context.tr(
              'Action impossible. Vérifiez votre connexion, puis réessayez.'));
    }
    return false;
  }
}

/// Titre d'une sanction, vu par le talent et par l'administrateur.
String sanctionTitle(BuildContext context, SanctionStatus status) =>
    switch (status) {
      SanctionStatus.warned => context.tr('Avertissement'),
      SanctionStatus.hidden =>
        context.tr('Fiche masquée par l\'administrateur'),
      SanctionStatus.banned => context.tr('Compte banni'),
    };

class SanctionTile extends StatelessWidget {
  const SanctionTile(this.sanction, {super.key, this.help});
  final Sanction sanction;
  final String? help;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      tileColor: colors.errorContainer,
      textColor: colors.onErrorContainer,
      iconColor: colors.onErrorContainer,
      leading: const Icon(Icons.gavel_outlined),
      title: Text(sanctionTitle(context, sanction.status)),
      subtitle: Text([
        context.tr('Motif : {}', [context.tr(sanction.reason)]),
        if (sanction.note.isNotEmpty) sanction.note,
        if (help != null) help!,
      ].join('\n')),
    );
  }
}
