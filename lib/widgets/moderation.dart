import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/moderation.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/screens/classify_screen.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/moderation_service.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/widgets/publish_gate.dart';

/// Exécute une action d'administration, après confirmation si [title] est
/// donné. Renvoie true si elle a réussi.
Future<bool> moderate(BuildContext context,
    {String? title,
    required Future<void> Function(String adminUid) action}) async {
  if (title != null &&
      !await confirm(context, title, context.tr('C\'est définitif.'),
          action: context.tr('Supprimer'))) {
    return false;
  }
  if (!context.mounted) return false;
  // Survivent à la page si l'administrateur revient en arrière.
  final messenger = ScaffoldMessenger.of(context);
  final done = context.tr('C\'est fait.');
  final failed = context
      .tr('Action impossible. Vérifiez votre connexion, puis réessayez.');
  var success = true;
  try {
    await action(context.read<AuthService>().currentUser!.uid);
  } catch (e) {
    debugPrint('Modération impossible : $e');
    success = false;
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(success ? done : failed)));
  return success;
}

/// Sanctionne un compte, après avoir demandé le motif.
Future<void> sanctionAccount(BuildContext context, String uid, String name,
    SanctionStatus status) async {
  final service = context.read<ModerationService>();
  final motive = await showDialog<(String, String)>(
      context: context, builder: (_) => _MotiveDialog(status));
  if (motive == null || !context.mounted) return;
  await moderate(context,
      action: (admin) => service.sanction(admin, uid, name, status,
          reason: motive.$1, note: motive.$2));
}

/// Choix du menu d'une fiche, pour l'administrateur.
List<PopupMenuEntry<VoidCallback>> moderationItems(
    BuildContext context, Profile profile, Sanction? sanction) {
  final service = context.read<ModerationService>();
  if (profile.uid == context.read<AuthService>().currentUser?.uid) return [];

  Future<void> punish(SanctionStatus status) =>
      sanctionAccount(context, profile.uid, profile.name, status);

  Future<void> delete() async {
    final deleted = await moderate(
      context,
      title: context.tr(
          'Supprimer la fiche de {}, ses photos, ses activités et ses avis ?',
          [profile.name]),
      action: (admin) => service.deleteProfile(admin, profile),
    );
    if (deleted && context.mounted) Navigator.pop(context);
  }

  final featured = featuredOf([profile], DateTime.now()) != null;
  return [
    const PopupMenuDivider(),
    PopupMenuItem(
      value: () => moderate(context,
          action: (admin) => service.setFeatured(admin, profile, !featured)),
      child: Text(featured
          ? context.tr('Retirer de la vedette')
          : context.tr('Choisir comme talent de la semaine')),
    ),
    PopupMenuItem(
      value: () => moderate(context,
          action: (admin) =>
              service.setVerified(admin, profile, !profile.verified)),
      child: Text(profile.verified
          ? context.tr('Retirer le badge « Vérifié »')
          : context.tr('Accorder le badge « Vérifié »')),
    ),
    if (sanction != null)
      PopupMenuItem(
        value: () => moderate(context,
            action: (admin) => service.lift(admin, profile.uid)),
        child: Text(context.tr('Lever la sanction')),
      ),
    PopupMenuItem(
      value: () => punish(SanctionStatus.warned),
      child: Text(context.tr('Avertir')),
    ),
    PopupMenuItem(
      value: () => punish(SanctionStatus.hidden),
      child: Text(context.tr('Masquer la fiche')),
    ),
    PopupMenuItem(
      value: () => punish(SanctionStatus.banned),
      child: Text(context.tr('Bannir')),
    ),
    PopupMenuItem(
      value: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => ClassifyScreen(profile))),
      child: Text(context.tr('Corriger la catégorie ou le lieu')),
    ),
    PopupMenuItem(
      value: delete,
      child: Text(context.tr('Supprimer la fiche')),
    ),
  ];
}

/// Motif, traduit pour le talent, et précision facultative.
class _MotiveDialog extends StatefulWidget {
  const _MotiveDialog(this.status);
  final SanctionStatus status;

  @override
  State<_MotiveDialog> createState() => _MotiveDialogState();
}

class _MotiveDialogState extends State<_MotiveDialog> {
  final _note = TextEditingController();
  String? _reason;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(sanctionTitle(context, widget.status)),
        scrollable: true,
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          RadioGroup<String>(
            groupValue: _reason,
            onChanged: (value) => setState(() => _reason = value),
            child: Column(children: [
              for (final reason in reportReasons)
                RadioListTile(
                  contentPadding: EdgeInsets.zero,
                  value: reason,
                  title: Text(context.tr(reason)),
                ),
            ]),
          ),
          TextField(
            controller: _note,
            maxLength: 300,
            minLines: 1,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: context.tr('Précision (facultatif)'),
              helperText: context.tr('Le talent verra ce texte.'),
            ),
          ),
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('Annuler')),
          ),
          FilledButton(
            onPressed: _reason == null
                ? null
                : () => Navigator.pop(context, (_reason!, _note.text.trim())),
            child: Text(context.tr('Appliquer')),
          ),
        ],
      );
}
