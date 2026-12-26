import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/screens/profile_screen.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/theme.dart';
import 'package:talents_local/widgets/common.dart';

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
  Widget build(BuildContext context) {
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
                text: 'Impossible de charger les talents.',
                action: FilledButton(
                  onPressed: () => setState(_load),
                  child: const Text('Réessayer'),
                ),
              ));
            }
            if (!snapshot.hasData) {
              return _message(const Center(child: CircularProgressIndicator()));
            }
            if (snapshot.data!.isEmpty) {
              return _message(const EmptyState(
                icon: Icons.people_outline,
                text: 'Aucun talent pour le moment.\n'
                    'Ajoutez le vôtre dans « Mon talent ».',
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
                text: 'Aucun talent ne correspond à votre recherche.',
                action: OutlinedButton(
                  onPressed: _clearFilters,
                  child: const Text('Effacer les filtres'),
                ),
              ));
            }
            return SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 240,
                  // Le texte grandit avec le réglage du téléphone.
                  mainAxisExtent:
                      144 + MediaQuery.textScalerOf(context).scale(72),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: profiles.length,
                itemBuilder: (_, index) => _ProfileCard(profiles[index]),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _message(Widget child) =>
      SliverFillRemaining(hasScrollBody: false, child: child);

  Widget _header() => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: brandGradient,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Talents Locaux',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Trouvez la bonne personne près de vous',
                  style: TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Nom, métier, ville…',
                    fillColor: Theme.of(context).colorScheme.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Effacer la recherche',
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
                tooltip: 'Choisir une province',
                label: _province ?? 'Toutes les provinces',
                selected: _province != null,
                // '' : un menu ne sait pas renvoyer null.
                options: {
                  '': 'Toutes les provinces',
                  for (final p in provinces) p: p,
                },
                onSelected: (value) =>
                    setState(() => _province = value.isEmpty ? null : value),
              ),
              _MenuPill<ProfileSort>(
                icon: Icons.sort,
                tooltip: 'Trier',
                label: _sort == ProfileSort.recent ? 'Actifs' : 'Nom',
                selected: false,
                options: const {
                  ProfileSort.recent: 'Actifs récemment',
                  ProfileSort.name: 'Nom',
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
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(category ?? 'Tous'),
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

class _ProfileCard extends StatelessWidget {
  const _ProfileCard(this.profile);
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget line(String text, TextStyle? style) =>
        Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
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
            Expanded(child: ProfilePhoto(profile)),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  line(profile.name, theme.textTheme.titleSmall),
                  line(profile.headline, theme.textTheme.bodySmall),
                  line(profile.place, muted),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
