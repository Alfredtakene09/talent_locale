import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/widgets/common.dart';

/// Signale une fiche, ou l'avis de [reviewUid] sur cette fiche.
Future<void> reportContent(BuildContext context, String profileUid,
    {String? reviewUid}) async {
  final service = context.read<ProfileService>();
  final reason = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(reviewUid == null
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
  if (reason == null) return;
  var sent = true;
  try {
    await service.report(profileUid, reason, reviewUid: reviewUid);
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
