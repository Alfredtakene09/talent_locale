import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/services/favorites.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/theme.dart';
import 'package:talents_local/widgets/app_menu.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/services/zone.dart';
import 'package:talents_local/widgets/country_picker.dart';
import 'package:talents_local/widgets/profile_grid.dart';

/// L'accueil : tous les talents visibles, sans compte.
class DirectoryScreen extends StatefulWidget {
  const DirectoryScreen({super.key});

  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  late Stream<List<Profile>> _profiles;
  late final _zone = context.read<Zone>();
  late String? _country = _zone.country;
  final _search = TextEditingController();
  String? _category;
  ProfileSort _sort = ProfileSort.recent;

  @override
  void initState() {
    super.initState();
    _load();
    _zone.addListener(_zoneChanged);
  }

  void _load() => _profiles =
      context.read<ProfileService>().visibleProfiles(country: _country);

  void _zoneChanged() => setState(() {
        if (_country == _zone.country) return;
        _country = _zone.country;
        _load();
      });

  Future<void> _chooseCountry() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final code = await pickCountry(context, world: true);
    if (code != null) _zone.chooseCountry(code.isEmpty ? null : code);
  }

  @override
  void dispose() {
    _zone.removeListener(_zoneChanged);
    _search.dispose();
    super.dispose();
  }

  void _clearFilters() => setState(() {
        _search.clear();
        _category = null;
        _zone.chooseRegion(null);
      });

  @override
  Widget build(BuildContext context) => Column(children: [
        // Fixe : les fiches ne passent pas sous l'heure en défilant.
        AnnotatedRegion(
          value: SystemUiOverlayStyle.light,
          child: Container(
            height: MediaQuery.paddingOf(context).top,
            color: brandColor,
          ),
        ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: _list(),
          ),
        ),
      ]);

  Widget _list() {
    return StreamBuilder<List<Profile>>(
        stream: _profiles,
        builder: (context, snapshot) => CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(child: _header()),
                SliverToBoxAdapter(child: _filters(snapshot.data ?? [])),
                _results(snapshot),
              ],
            ));
  }

  Widget _results(AsyncSnapshot<List<Profile>> snapshot) {
    if (snapshot.hasError) {
      return _message(EmptyState(
        icon: Icons.cloud_off_outlined,
        text: context.tr('Impossible de charger les talents.'),
        action: FilledButton(
          onPressed: () => setState(_load),
          child: Text(context.tr('Réessayer')),
        ),
      ));
    }
    // L'ancien pays reste dans snapshot pendant que le nouveau charge.
    if (snapshot.connectionState == ConnectionState.waiting) {
      return _message(const Center(child: CircularProgressIndicator()));
    }
    if (snapshot.data!.isEmpty) {
      return _message(EmptyState(
        icon: Icons.people_outline,
        text: context.tr('Aucun talent pour le moment.\n'
            'Ajoutez le vôtre dans « Mon talent ».'),
        action: _country == null ? null : _worldButton(),
      ));
    }
    final blocked = context.watch<Blocked>();
    final profiles = filterProfiles(
      [
        for (final p in snapshot.data!)
          if (!blocked.contains(p.uid)) p
      ],
      query: _search.text,
      category: _category,
      province: _zone.region,
      sort: _sort,
    );
    if (profiles.isEmpty) {
      return _message(EmptyState(
        icon: Icons.search_off,
        text: context.tr('Aucun talent ne correspond à votre recherche.'),
        action: Column(children: [
          OutlinedButton(
              onPressed: _clearFilters,
              child: Text(context.tr('Effacer les filtres'))),
          if (_country != null) _worldButton(),
        ]),
      ));
    }
    return ProfileGrid(profiles);
  }

  Widget _worldButton() => TextButton(
        onPressed: () => _zone.chooseCountry(null),
        child: Text(context.tr('Voir dans le monde entier')),
      );

  Widget _message(Widget child) =>
      SliverFillRemaining(hasScrollBody: false, child: child);

  Widget _header() => DecoratedBox(
        decoration: const BoxDecoration(
          color: brandColor,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  // Aligne l'icône du menu sur le texte du dessous.
                  Transform.translate(
                    offset: Offset(
                        Directionality.of(context) == TextDirection.ltr
                            ? -12
                            : 12,
                        0),
                    child: const MenuButton(color: Colors.white),
                  ),
                  Expanded(
                    child: Text(
                      'TALENTS LOCAUX',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(
                              color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const LanguageButton(),
                ]),
                Text(
                  context.tr('Trouvez la bonne personne près de vous'),
                  style: TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: context.tr('Nom, métier, ville…'),
                    fillColor: Theme.of(context).colorScheme.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: context.tr('Effacer la recherche'),
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(_search.clear),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _regionPill(String country, List<Profile> profiles) {
    final all = country == 'TD'
        ? context.tr('Toutes les provinces')
        : context.tr('Toutes les régions');
    final region = _zone.region;
    return _MenuPill<String>(
      icon: Icons.place_outlined,
      tooltip: context.tr('Choisir une région'),
      label: region != null
          ? context.regionName(country, region)
          : country == 'TD'
              ? context.tr('Provinces')
              : context.tr('Régions'),
      selected: region != null,
      // '' : un menu ne sait pas renvoyer null.
      options: {
        '': all,
        for (final r in country == 'TD' ? provinces : regionsOf(profiles))
          r: context.regionName(country, r),
      },
      onSelected: (value) => _zone.chooseRegion(value.isEmpty ? null : value),
    );
  }

  Widget _filters(List<Profile> profiles) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Toujours sur une ligne ; défile si un nom de pays est trop long.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(spacing: 6, children: [
              ActionChip(
                avatar: const Icon(Icons.public),
                labelPadding: _pillPadding,
                tooltip: context.tr('Choisir un pays'),
                label: Text('${switch (_country) {
                  null => context.tr('Monde entier'),
                  final code => context.countryName(code),
                }} ▾'),
                backgroundColor:
                    Theme.of(context).colorScheme.secondaryContainer,
                onPressed: _chooseCountry,
              ),
              if (_country case final country?) _regionPill(country, profiles),
              _MenuPill<ProfileSort>(
                icon: Icons.sort,
                tooltip: context.tr('Trier'),
                label: switch (_sort) {
                  ProfileSort.recent => context.tr('Actifs'),
                  ProfileSort.rating => context.tr('Mieux notés'),
                  ProfileSort.name => context.tr('Nom'),
                },
                selected: false,
                options: {
                  ProfileSort.recent: context.tr('Actifs récemment'),
                  ProfileSort.rating: context.tr('Mieux notés'),
                  ProfileSort.name: context.tr('Nom'),
                },
                onSelected: (value) => setState(() => _sort = value),
              ),
            ]),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              for (final category in [null, ...talentCategories])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(category == null
                        ? context.tr('Tous')
                        : context.tr(category)),
                    selected: _category == category,
                    onSelected: (_) => setState(() => _category = category),
                  ),
                ),
            ]),
          ),
        ],
      );
}

const _pillPadding = EdgeInsetsDirectional.only(start: 6, end: 2);

class _MenuPill<T> extends StatelessWidget {
  const _MenuPill({
    required this.icon,
    required this.tooltip,
    required this.label,
    required this.selected,
    required this.options,
    required this.onSelected,
  });
  final IconData icon;
  final String tooltip;
  final String label;
  final bool selected;
  final Map<T, String> options;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => PopupMenuButton<T>(
        tooltip: tooltip,
        onSelected: onSelected,
        itemBuilder: (_) => [
          for (final MapEntry(:key, :value) in options.entries)
            PopupMenuItem(value: key, child: Text(value)),
        ],
        child: Chip(
          avatar: Icon(icon),
          labelPadding: _pillPadding,
          label: Text('$label ▾'),
          backgroundColor: selected
              ? Theme.of(context).colorScheme.secondaryContainer
              : null,
        ),
      );
}
