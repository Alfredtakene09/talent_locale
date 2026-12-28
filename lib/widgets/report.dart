import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/widgets/common.dart';

/// Signale une fiche, l'avis de [reviewUid] sur cette fiche, ou, avec
/// [request], la demande de ce compte.
Future<void> reportContent(BuildContext context, String profileUid,
    {String? reviewUid, bool request = false}) async {
  final service = context.read<ProfileService>();
  final auth = context.read<AuthService>();
  final reason = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(request
          ? context.tr('Pourquoi signaler cette demande ?')
          : reviewUid == null
              ? context.tr('Pourquoi signaler cette fiche ?')
              : context.tr('Pourquoi signaler cet avis ?')),
      children: [
        for (final reason in reportReasons)
          SimpleDialogOption(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            onPressed: () => Navigator.pop(context, reason),
            child: Text(context.tr(reason)),
          ),
        SimpleDialogOption(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('Annuler'),
              style: TextStyle(color: Theme.of(context).colorScheme.primary)),
        ),
      ],
    ),
  );
  if (reason == null || !context.mounted) return;
  if (auth.currentUser == null &&
      !await confirm(
          context,
          context.tr('Signaler'),
          context
              .tr('Pour éviter les faux signalements, connectez-vous avec un '
                  'compte Google. La personne ne saura pas qui l\'a signalée.'),
          action: context.tr('Continuer avec Google'))) {
    return;
  }
  var sent = true;
  try {
    if (auth.currentUser == null && !await auth.signInWithGoogle()) return;
    await service.report(auth.currentUser!.uid, profileUid, reason,
        reviewUid: reviewUid, request: request);
  } catch (e) {
    debugPrint('Signalement non envoyé : $e');
    sent = false;
  }
  if (!context.mounted) return;
  showMessage(
      context,
      sent
          ? context.tr('Merci, votre signalement a été envoyé.')
          : context.tr('Signalement non envoyé. Vérifiez votre connexion.'));
}
