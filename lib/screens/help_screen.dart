import 'package:flutter/material.dart';
import 'package:talents_local/language.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.tr('Aide et conseils'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _Section(context.tr('Trouver un talent'), [
              (
                Icons.public,
                context
                    .tr('Choisissez votre pays, un autre, ou le monde entier.')
              ),
              (
                Icons.search,
                context.tr('Cherchez un nom, un métier ou une ville.')
              ),
              (
                Icons.place_outlined,
                context.tr('Filtrez par région et par catégorie.')
              ),
              (
                Icons.chat_outlined,
                context.tr(
                    'Contactez la personne directement, sans créer de compte.')
              ),
              (
                Icons.favorite_border,
                context
                    .tr('Touchez le cœur pour la retrouver dans vos favoris.')
              ),
              (
                Icons.person_search_outlined,
                context.tr('Vous ne trouvez pas ? Publiez votre besoin dans '
                    '« Je cherche » : les talents vous contacteront.')
              ),
              (
                Icons.rate_review_outlined,
                context.tr(
                    'Après une prestation, donnez votre avis sur sa fiche avec un '
                    'compte Google.')
              ),
            ]),
            _Section(context.tr('Promouvoir votre talent'), [
              (
                Icons.star_outline,
                context.tr('Inscrivez-vous dans « Mon talent ».')
              ),
              (
                Icons.badge_outlined,
                context.tr(
                    'Créez votre fiche et choisissez les coordonnées à montrer.')
              ),
              (
                Icons.photo_library_outlined,
                context
                    .tr('Publiez vos photos, vos activités et vos liens vidéo.')
              ),
            ]),
            _Section(context.tr('Rester prudent'), [
              (
                Icons.verified_user_outlined,
                context.tr(
                    'Seuls les talents avec le badge « Vérifié » ont été contrôlés '
                    'par Fredev. Restez prudent avec les autres.')
              ),
              (
                Icons.payments_outlined,
                context.tr('Évitez de payer d\'avance une personne que vous ne '
                    'connaissez pas.')
              ),
              (
                Icons.groups_outlined,
                context
                    .tr('Pour un premier rendez-vous, préférez un lieu public.')
              ),
              (
                Icons.flag_outlined,
                context.tr(
                    'Une fiche vous semble fausse ou choquante ? Ouvrez-la, puis '
                    'touchez le drapeau pour la signaler. Vous pouvez aussi '
                    'bloquer ce talent dans « Plus d\'options ».')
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
