import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/theme.dart';
import 'package:talents_local/widgets/app_menu.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/widgets/profile_grid.dart';

/// L'accueil : tous les talents visibles, sans compte.
class DirectoryScreen extends StatefulWidget {
  const DirectoryScreen({super.key});

  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  late Stream<List<Profile>> _profiles;
  final _search = TextEditingController();
  String? _category;
  String? _province;
  ProfileSort _sort = ProfileSort.recent;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => _profiles = context.read<ProfileService>().visibleProfiles();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearFilters() => setState(() {
        _search.clear();
        _category = null;
        _province = null;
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
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(child: _header()),
        SliverToBoxAdapter(child: _filters()),
        StreamBuilder<List<Profile>>(
          stream: _profiles,
          builder: (context, snapshot) {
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
            if (!snapshot.hasData) {
              return _message(const Center(child: CircularProgressIndicator()));
            }
            if (snapshot.data!.isEmpty) {
              return _message(EmptyState(
                icon: Icons.people_outline,
                text: context.tr('Aucun talent pour le moment.\n'
                    'Ajoutez le vôtre dans « Mon talent ».'),
              ));
            }
            final profiles = filterProfiles(
              snapshot.data!,
              query: _search.text,
              category: _category,
              province: _province,
              sort: _sort,
            );
            if (profiles.isEmpty) {
              return _message(EmptyState(
                icon: Icons.search_off,
                text:
                    context.tr('Aucun talent ne correspond à votre recherche.'),
                action: OutlinedButton(
                  onPressed: _clearFilters,
                  child: Text(context.tr('Effacer les filtres')),
                ),
              ));
            }
            return ProfileGrid(profiles);
          },
        ),
      ],
    );
  }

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
                      'Talents Locaux',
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

  Widget _filters() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Wrap(spacing: 8, children: [
              _MenuPill<String>(
                icon: Icons.place_outlined,
                tooltip: context.tr('Choisir une province'),
                label: context.tr(_province ?? 'Toutes les provinces'),
                selected: _province != null,
                // '' : un menu ne sait pas renvoyer null.
                options: {
                  '': context.tr('Toutes les provinces'),
                  for (final p in provinces) p: context.tr(p),
                },
                onSelected: (value) =>
                    setState(() => _province = value.isEmpty ? null : value),
              ),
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
          label: Text('$label ▾'),
          backgroundColor: selected
              ? Theme.of(context).colorScheme.secondaryContainer
              : null,
        ),
      );
}
