import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/services/favorites.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/widgets/common.dart';

/// Talents que le visiteur a retirés de son annuaire.
class BlockedScreen extends StatefulWidget {
  const BlockedScreen({super.key});

  @override
  State<BlockedScreen> createState() => _BlockedScreenState();
}

class _BlockedScreenState extends State<BlockedScreen> {
  late final _profiles =
      context.read<ProfileService>().profilesOf(context.read<Blocked>().uids);

  @override
  Widget build(BuildContext context) {
    final blocked = context.watch<Blocked>();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Talents bloqués'))),
      body: FutureBuilder<List<Profile>>(
        future: _profiles,
        builder: (context, snapshot) {
          if (!snapshot.hasData && !snapshot.hasError) {
            return const Center(child: CircularProgressIndicator());
          }
          final names = {
            for (final p in snapshot.data ?? <Profile>[]) p.uid: p.name
          };
          return ListView(children: [
            if (blocked.count == 0)
              EmptyState(
                  icon: Icons.block, text: context.tr('Aucun talent bloqué.')),
            for (final uid in blocked.uids)
              ListTile(
                title: Text(names[uid] ?? context.tr('Fiche indisponible')),
                trailing: TextButton(
                  onPressed: () => blocked.toggle(uid),
                  child: Text(context.tr('Débloquer')),
                ),
              ),
          ]);
        },
      ),
    );
  }
}
