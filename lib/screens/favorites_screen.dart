import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/services/favorites.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/widgets/profile_grid.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  late final _profiles =
      context.read<ProfileService>().profilesOf(context.read<Favorites>().uids);

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<Favorites>();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Mes favoris'))),
      body: FutureBuilder<List<Profile>>(
        future: _profiles,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return EmptyState(
              icon: Icons.cloud_off_outlined,
              text: context.tr('Impossible de charger vos favoris.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final profiles = filterProfiles(
            [
              for (final p in snapshot.data!)
                if (favorites.contains(p.uid)) p
            ],
            sort: ProfileSort.name,
          );
          if (profiles.isEmpty) {
            return EmptyState(
              icon: Icons.favorite_border,
              text: favorites.count == 0
                  ? context
                      .tr('Touchez le cœur d\'un talent pour le retrouver ici.')
                  : context.tr(
                      'Vos favoris ne sont plus visibles dans l\'annuaire.'),
            );
          }
          return CustomScrollView(slivers: [
            const SliverPadding(padding: EdgeInsets.only(top: 8)),
            ProfileGrid(profiles),
          ]);
        },
      ),
    );
  }
}
