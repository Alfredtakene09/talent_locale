import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/moderation.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/screens/profile_screen.dart';
import 'package:talents_local/screens/requests_screen.dart';
import 'package:talents_local/services/moderation_service.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/widgets/country_picker.dart';
import 'package:talents_local/widgets/moderation.dart';
import 'package:talents_local/widgets/publish_gate.dart';

/// Signalements, fiches, sanctions et journal. Les actions sur une fiche sont
/// dans le menu de sa page.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  late final _service = context.read<ModerationService>();
  late final _profiles = _service.profiles();
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(Profile? profile) => profile == null
      ? showMessage(context, context.tr('Cette fiche n\'existe plus.'))
      : Navigator.push(
          context, MaterialPageRoute(builder: (_) => ProfileScreen(profile)));

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 4,
        child: Scaffold(
          appBar: AppBar(
            title: Text(context.tr('Administration')),
            bottom: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                Tab(text: context.tr('Signalements')),
                Tab(text: context.tr('Fiches')),
                Tab(text: context.tr('Sanctions')),
                Tab(text: context.tr('Journal')),
              ],
            ),
          ),
          body: StreamBuilder<List<Profile>>(
            stream: _profiles,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                debugPrint('Administration refusée : ${snapshot.error}');
                return EmptyState(
                  icon: Icons.lock_outline,
                  text: context.tr('Accès impossible. Déconnectez-vous, puis '
                      'reconnectez-vous avec le compte Google administrateur.'),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final profiles = snapshot.data!;
              final byUid = {for (final p in profiles) p.uid: p};
              return TabBarView(children: [
                _ListTab(
                  load: _service.reports,
                  empty: context.tr('Aucun signalement à traiter.'),
                  tile: (report) => _report(report, byUid[report.profileUid]),
                ),
                _profileList(profiles),
                _ListTab(
                  load: _service.sanctions,
                  empty: context.tr('Aucune sanction en cours.'),
                  tile: (sanction) => _sanction(sanction, byUid[sanction.uid]),
                ),
                _ListTab(
                  load: _service.log,
                  empty: context.tr('Aucune action pour le moment.'),
                  tile: _entry,
                ),
              ]);
            },
          ),
        ),
      );

  Widget _report(Report report, Profile? profile) => ListTile(
        leading: const Icon(Icons.flag_outlined),
        title: Text(report.isRequest
            ? context.tr('Demande « Je cherche »')
            : profile?.name ?? context.tr('Fiche indisponible')),
        subtitle: Text([
          context.tr(report.reason),
          if (report.reviewUid != null) context.tr('Concerne un avis'),
          shortDate(context, report.createdAt),
        ].join(' · ')),
        trailing: IconButton(
          tooltip: context.tr('Marquer comme traité'),
          icon: const Icon(Icons.check),
          onPressed: () => moderate(context,
              action: (admin) =>
                  _service.closeReport(admin, report, profile?.name ?? '')),
        ),
        onTap: () => report.isRequest
            ? Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => RequestScreen(report.profileUid)))
            : _open(profile),
      );

  Widget _sanction(Sanction sanction, Profile? profile) => ListTile(
        leading: const Icon(Icons.gavel_outlined),
        title: Text(sanction.name),
        subtitle: Text('${sanctionTitle(context, sanction.status)} · '
            '${context.tr(sanction.reason)}'),
        trailing: TextButton(
          onPressed: () => moderate(context,
              action: (admin) => _service.lift(admin, sanction.uid)),
          child: Text(context.tr('Lever')),
        ),
        onTap: () => _open(profile),
      );

  Widget _entry(LogEntry entry) => ListTile(
        title: Text([
          switch (entry.action) {
            LogAction.warned => context.tr('Avertissement'),
            LogAction.hidden => context.tr('Fiche masquée'),
            LogAction.banned => context.tr('Compte banni'),
            LogAction.lifted => context.tr('Sanction levée'),
            LogAction.edited => context.tr('Catégorie ou lieu corrigé'),
            LogAction.profileDeleted => context.tr('Fiche supprimée'),
            LogAction.postDeleted => context.tr('Activité supprimée'),
            LogAction.reviewDeleted => context.tr('Avis supprimé'),
            LogAction.requestDeleted => context.tr('Demande supprimée'),
            LogAction.reportClosed => context.tr('Signalement traité'),
            LogAction.verified => context.tr('Badge « Vérifié » accordé'),
            LogAction.unverified => context.tr('Badge « Vérifié » retiré'),
            LogAction.featured => context.tr('Talent de la semaine'),
            LogAction.unfeatured => context.tr('Retiré de la vedette'),
          },
          if (entry.name.isNotEmpty) entry.name,
        ].join(' · ')),
        subtitle: Text([
          if (entry.reason.isNotEmpty) context.tr(entry.reason),
          if (entry.note.isNotEmpty) entry.note,
          shortDate(context, entry.at),
        ].join(' · ')),
      );

  Widget _profileList(List<Profile> profiles) {
    final found = filterProfiles(profiles, query: _search.text);
    return ListView.builder(
      itemCount: found.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: context.tr('Nom, métier, ville…'),
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          );
        }
        final profile = found[index - 1];
        return ListTile(
          title: Text(profile.name),
          subtitle: Text('${profile.headline} · '
              '${profile.placeIn(context.regionName(profile.country, profile.province), context.countryName(profile.country))}'),
          trailing: profile.visible
              ? null
              : Icon(Icons.visibility_off_outlined,
                  semanticLabel: context.tr('Fiche masquée')),
          onTap: () => _open(profile),
        );
      },
    );
  }
}

/// Liste suivie en direct, rechargée à chaque ouverture de l'onglet.
class _ListTab<T> extends StatefulWidget {
  const _ListTab({required this.load, required this.empty, required this.tile});
  final Stream<List<T>> Function() load;
  final String empty;
  final Widget Function(T item) tile;

  @override
  State<_ListTab<T>> createState() => _ListTabState<T>();
}

class _ListTabState<T> extends State<_ListTab<T>> {
  late final _items = widget.load();

  @override
  Widget build(BuildContext context) => StreamBuilder<List<T>>(
        stream: _items,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return EmptyState(
              icon: Icons.cloud_off_outlined,
              text: context.tr('Impossible de charger cette liste.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data!;
          if (items.isEmpty) {
            return EmptyState(icon: Icons.done_all, text: widget.empty);
          }
          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (_, index) => widget.tile(items[index]),
          );
        },
      );
}
