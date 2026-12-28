import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/widgets/forms.dart';

final termsPage =
    Uri.parse('https://talent-local-3ea09.web.app/conditions.html');

/// Règles d'utilisation. Avec [accept], renvoie true une fois acceptées.
class TermsScreen extends StatefulWidget {
  const TermsScreen({super.key, this.accept = false});
  final bool accept;

  @override
  State<TermsScreen> createState() => _TermsScreenState();
}

class _TermsScreenState extends State<TermsScreen> {
  bool _checked = false;
  bool _busy = false;

  Future<void> _accept() async {
    setState(() => _busy = true);
    try {
      await context
          .read<ProfileService>()
          .acceptTerms(context.read<AuthService>().currentUser!.uid);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Règles non acceptées : $e');
      if (!mounted) return;
      setState(() => _busy = false);
      showMessage(
          context,
          context.tr(
              'Action impossible. Vérifiez votre connexion, puis réessayez.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Changer ce texte : augmenter termsVersion, et suivre site/conditions.
    final rules = [
      (
        Icons.badge_outlined,
        context.tr('Avoir 18 ans ou plus, avec une seule fiche par personne.')
      ),
      (
        Icons.verified_user_outlined,
        context.tr(
            'Donner sa vraie identité et ses propres contacts. Ils sont visibles par tous.')
      ),
      (
        Icons.photo_library_outlined,
        context.tr(
            'Publier seulement des photos et des vidéos que vous avez le droit d\'utiliser.')
      ),
      (
        Icons.block,
        context.tr(
            'Sont interdits : arnaque, contenu sexuel, violence, haine, harcèlement, produits illégaux et faux avis.')
      ),
      (
        Icons.gavel_outlined,
        context.tr(
            'Sanctions : avertissement, fiche masquée, puis bannissement. Un cas grave entraîne un bannissement immédiat.')
      ),
      (
        Icons.mail_outline,
        context.tr('Pour contester une décision, écrivez à {}.', [adminEmail])
      ),
      (
        Icons.handshake_outlined,
        context.tr(
            'Fredev met les personnes en contact, mais ne garantit ni le travail ni les paiements.')
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Règles d\'utilisation'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (icon, text) in rules)
            ListTile(leading: Icon(icon), title: Text(text)),
          Align(
            child: TextButton(
              onPressed: () => openLink(context, termsPage, '$termsPage'),
              child: Text(context.tr('Lire le texte complet')),
            ),
          ),
          if (widget.accept) ...[
            CheckboxListTile(
              value: _checked,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                  context.tr('J\'ai 18 ans ou plus et j\'accepte ces règles.')),
              onChanged:
                  _busy ? null : (value) => setState(() => _checked = value!),
            ),
            const SizedBox(height: 8),
            SubmitButton(
              label: context.tr('Accepter et continuer'),
              busy: _busy,
              onPressed: _checked ? _accept : null,
            ),
          ],
        ]),
      ),
    );
  }
}
