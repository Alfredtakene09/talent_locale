import 'package:flutter/material.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Aide et conseils')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: const [
            _Section('Trouver un talent', [
              (Icons.search, 'Cherchez un nom, un métier ou une ville.'),
              (Icons.place_outlined, 'Filtrez par province et par catégorie.'),
              (
                Icons.chat_outlined,
                'Contactez la personne directement, sans créer de compte.'
              ),
              (
                Icons.favorite_border,
                'Touchez le cœur pour la retrouver dans vos favoris.'
              ),
              (
                Icons.rate_review_outlined,
                'Après une prestation, donnez votre avis sur sa fiche avec un '
                    'compte Google.'
              ),
            ]),
            _Section('Promouvoir votre talent', [
              (Icons.star_outline, 'Inscrivez-vous dans « Mon talent ».'),
              (
                Icons.badge_outlined,
                'Créez votre fiche et choisissez les coordonnées à montrer.'
              ),
              (
                Icons.photo_library_outlined,
                'Publiez vos photos, vos activités et vos liens vidéo.'
              ),
            ]),
            _Section('Rester prudent', [
              (
                Icons.verified_user_outlined,
                'Les identités et les numéros ne sont pas vérifiés.'
              ),
              (
                Icons.payments_outlined,
                'Évitez de payer d\'avance une personne que vous ne '
                    'connaissez pas.'
              ),
              (
                Icons.groups_outlined,
                'Pour un premier rendez-vous, préférez un lieu public.'
              ),
              (
                Icons.flag_outlined,
                'Une fiche vous semble fausse ou choquante ? Ouvrez-la, puis '
                    'touchez le drapeau pour la signaler.'
              ),
            ]),
          ],
        ),
      );
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.lines);
  final String title;
  final List<(IconData, String)> lines;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(title,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                for (final (icon, text) in lines)
                  ListTile(leading: Icon(icon), title: Text(text)),
              ],
            ),
          ),
        ),
      );
}
