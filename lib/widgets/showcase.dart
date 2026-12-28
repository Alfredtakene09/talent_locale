import 'package:flutter/material.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/screens/profile_screen.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/widgets/country_picker.dart';
import 'package:talents_local/widgets/profile_grid.dart';
import 'package:talents_local/widgets/reviews.dart';

/// Haut de l'accueil : talent de la semaine et nouveaux talents. Vide s'il n'y
/// a rien à montrer.
class Showcase extends StatelessWidget {
  const Showcase(this.profiles, {super.key});
  final List<Profile> profiles;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final featured = featuredOf(profiles, now);
    final newcomers = newcomersOf(profiles, now);
    if (featured == null && newcomers.isEmpty) return const SizedBox.shrink();
    Widget title(String text) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SectionTitle(text),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (featured != null) ...[
        title(context.tr('Talent de la semaine')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _FeaturedCard(featured),
        ),
      ],
      if (newcomers.isNotEmpty) ...[
        title(context.tr('Nouveaux talents')),
        SizedBox(
          height: profileCardHeight(context) - 24,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none, // garde l'ombre des cartes
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: newcomers.length,
            separatorBuilder: (_, index) => const SizedBox(width: 12),
            itemBuilder: (_, index) =>
                SizedBox(width: 148, child: ProfileCard(newcomers[index])),
          ),
        ),
      ],
      title(context.tr('Tous les talents')),
    ]);
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard(this.profile);
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      color: colors.secondaryContainer,
      child: InkWell(
        onTap: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => ProfileScreen(profile))),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 148),
              child: SizedBox(
                width: 124,
                child: Stack(fit: StackFit.expand, children: [
                  ProfilePhoto(profile),
                ]),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TalentName(profile,
                        maxLines: 2, style: theme.textTheme.titleMedium),
                    Text(profile.headline,
                        textDirection: directionOf(profile.headline),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Text(context.placeOf(profile),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall),
                    if (profile.ratingCount > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: RatingLabel(profile),
                      ),
                  ],
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

const _icons = {
  'Couture et mode': Icons.checkroom,
  'Coiffure et beauté': Icons.content_cut,
  'Cuisine et pâtisserie': Icons.cake,
  'Musique': Icons.music_note,
  'Danse et théâtre': Icons.theater_comedy,
  'Photo et vidéo': Icons.photo_camera,
  'Arts et design': Icons.palette,
  'Artisanat': Icons.handyman,
  'Bâtiment et réparation': Icons.home_repair_service,
  'Informatique': Icons.computer,
  'Cours et formation': Icons.school,
  'Sport': Icons.sports_soccer,
  'Autre': Icons.more_horiz,
};

/// Catégories en grandes vignettes, à faire défiler.
class CategoryBar extends StatelessWidget {
  const CategoryBar(
      {super.key, required this.selected, required this.onSelected});
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final (index, category) in [null, ...talentCategories].indexed)
            _tile(context, index, category),
        ]),
      );

  Widget _tile(BuildContext context, int index, String? category) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final isSelected = category == selected;
    // Une couleur unie par catégorie.
    Color tone(double light) =>
        HSLColor.fromAHSL(1, (140 + index * 47) % 360, 0.4, light).toColor();
    return Semantics(
      button: true,
      selected: isSelected,
      child: InkWell(
        onTap: () => onSelected(category),
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: 92,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Column(children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: tone(dark ? 0.24 : 0.88),
                  borderRadius: BorderRadius.circular(16),
                  border: isSelected
                      ? Border.all(color: theme.colorScheme.primary, width: 3)
                      : null,
                ),
                child: Icon(
                    category == null
                        ? Icons.apps
                        : _icons[category] ?? Icons.more_horiz,
                    size: 34,
                    color: tone(dark ? 0.82 : 0.28)),
              ),
              const SizedBox(height: 4),
              Text(
                category == null ? context.tr('Tous') : context.tr(category),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium
                    ?.copyWith(fontWeight: isSelected ? FontWeight.bold : null),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
