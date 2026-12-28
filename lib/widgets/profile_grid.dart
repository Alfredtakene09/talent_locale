import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/screens/profile_screen.dart';
import 'package:talents_local/services/favorites.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/widgets/country_picker.dart';
import 'package:talents_local/widgets/reviews.dart';

/// Grille de fiches, à placer dans un CustomScrollView.
class ProfileGrid extends StatelessWidget {
  const ProfileGrid(this.profiles, {super.key});
  final List<Profile> profiles;

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        sliver: SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 240,
            mainAxisExtent: profileCardHeight(context),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: profiles.length,
          itemBuilder: (_, index) => ProfileCard(profiles[index]),
        ),
      );
}

/// Le texte grandit avec le réglage du téléphone.
double profileCardHeight(BuildContext context) =>
    144 + MediaQuery.textScalerOf(context).scale(72);

class ProfileCard extends StatelessWidget {
  const ProfileCard(this.profile, {super.key});
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget line(String text, TextStyle? style) => Text(text,
        textDirection: directionOf(text),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: style);
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Card(
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ProfileScreen(profile)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(fit: StackFit.expand, children: [
                ProfilePhoto(profile),
                Align(
                  alignment: AlignmentDirectional.topEnd,
                  child: FavoriteButton(profile, onPhoto: true),
                ),
                // « Disponible » se lit dans la fiche : ici, ce qui change la
                // décision d'appeler.
                if (profile.availability case final availability?
                    when availability != Availability.available)
                  Align(
                    alignment: AlignmentDirectional.topStart,
                    child: Container(
                      margin:
                          const EdgeInsetsDirectional.fromSTEB(6, 12, 52, 0),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child:
                          AvailabilityLabel(availability, color: Colors.white),
                    ),
                  ),
                if (profile.ratingCount > 0)
                  Align(
                    alignment: AlignmentDirectional.bottomStart,
                    child: Container(
                      margin: const EdgeInsets.all(6),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: RatingLabel(profile, color: Colors.white),
                    ),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TalentName(profile,
                      maxLines: 1, style: theme.textTheme.titleSmall),
                  line(profile.headline, theme.textTheme.bodySmall),
                  line(context.placeOf(profile), muted),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton(this.profile, {super.key, this.onPhoto = false});
  final Profile profile;

  /// Posé sur une photo : fond sombre pour rester visible.
  final bool onPhoto;

  @override
  Widget build(BuildContext context) {
    final favorite = context.watch<Favorites>().contains(profile.uid);
    return IconButton(
      tooltip: favorite
          ? context.tr('Retirer des favoris')
          : context.tr('Ajouter aux favoris'),
      style: onPhoto
          ? IconButton.styleFrom(
              backgroundColor: Colors.black45, foregroundColor: Colors.white)
          : null,
      icon: Icon(favorite ? Icons.favorite : Icons.favorite_border),
      onPressed: () => context.read<Favorites>().toggle(profile.uid),
    );
  }
}
