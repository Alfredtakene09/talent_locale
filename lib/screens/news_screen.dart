import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/post.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/screens/profile_screen.dart';
import 'package:talents_local/services/favorites.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/services/zone.dart';
import 'package:talents_local/widgets/app_menu.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/widgets/country_picker.dart';
import 'package:talents_local/widgets/post_card.dart';
import 'package:talents_local/widgets/profile_grid.dart';

/// Dernières activités du pays choisi sur l'accueil, ou des favoris.
class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  late Future<List<(Profile, Post)>> _news;
  String? _country;
  bool _favorites = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final country = context.watch<Zone>().country;
    if (_started && country == _country) return;
    _started = true;
    _country = country;
    _load();
  }

  void _load() => _news = context.read<ProfileService>().news(
      country: _country,
      uids: _favorites ? context.read<Favorites>().uids : null);

  Future<void> _refresh() async {
    setState(_load);
    // L'erreur est montrée par la page.
    await _news.then((_) {}, onError: (_) {});
  }

  void _show({required bool favorites}) => setState(() {
        _favorites = favorites;
        _load();
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          leading: const MenuButton(),
          title: Text(context.tr('Nouveautés')),
        ),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Wrap(spacing: 8, children: [
              ChoiceChip(
                label: Text(_country == null
                    ? context.tr('Monde entier')
                    : context.countryName(_country!)),
                selected: !_favorites,
                onSelected: (_) => _show(favorites: false),
              ),
              ChoiceChip(
                label: Text(context.tr('Mes favoris')),
                selected: _favorites,
                onSelected: (_) => _show(favorites: true),
              ),
            ]),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: FutureBuilder<List<(Profile, Post)>>(
                future: _news,
                builder: (context, snapshot) => _list(snapshot),
              ),
            ),
          ),
        ]),
      );

  Widget _list(AsyncSnapshot<List<(Profile, Post)>> snapshot) {
    if (snapshot.connectionState != ConnectionState.done) {
      return const Center(child: CircularProgressIndicator());
    }
    final blocked = context.watch<Blocked>();
    final news = [
      for (final item in snapshot.data ?? <(Profile, Post)>[])
        if (!blocked.contains(item.$1.uid)) item
    ];
    if (snapshot.hasError || news.isEmpty) {
      // Défilable, pour pouvoir tirer et actualiser.
      return ListView(children: [
        if (snapshot.hasError)
          EmptyState(
            icon: Icons.cloud_off_outlined,
            text: context.tr('Impossible de charger les activités.'),
            action: FilledButton(
              onPressed: () => setState(_load),
              child: Text(context.tr('Réessayer')),
            ),
          )
        else if (_favorites)
          EmptyState(
            icon: Icons.favorite_border,
            text: context.tr('Touchez le cœur d\'un talent pour suivre ses '
                'activités ici.'),
          )
        else
          EmptyState(
            icon: Icons.campaign_outlined,
            text: context.tr('Aucune activité pour le moment.'),
            action: _country == null
                ? null
                : TextButton(
                    onPressed: () => context.read<Zone>().chooseCountry(null),
                    child: Text(context.tr('Voir dans le monde entier')),
                  ),
          ),
      ]);
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: news.length,
      separatorBuilder: (_, index) => const SizedBox(height: 12),
      itemBuilder: (_, index) {
        final (profile, post) = news[index];
        return PostCard(
          profile,
          post,
          key: ValueKey(post.id),
          header: ListTile(
            leading: ClipOval(
              child: SizedBox.square(
                  dimension: 40, child: ProfilePhoto(profile, fontSize: 16)),
            ),
            title: TalentName(profile, maxLines: 1),
            subtitle: Text(profile.headline,
                textDirection: directionOf(profile.headline),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            trailing: FavoriteButton(profile),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => ProfileScreen(profile))),
          ),
        );
      },
    );
  }
}
