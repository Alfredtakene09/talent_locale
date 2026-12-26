import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/models/talent.dart';
import 'package:talents_local/screens/auth_screen.dart';
import 'package:talents_local/screens/conversations_screen.dart';
import 'package:talents_local/screens/create_talent_screen.dart';
import 'package:talents_local/screens/talent_detail_screen.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/talent_service.dart';
import 'package:talents_local/widgets/talent_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final Stream<List<Talent>> _talents;
  late final Stream<User?> _user;
  String _category = 'Tous';
  String _city = '';

  @override
  void initState() {
    super.initState();
    _talents = context.read<TalentService>().getAllTalents();
    _user = context.read<AuthService>().authStateChanges;
  }

  /// Ouvre [screen], après connexion si besoin.
  Future<void> _openSignedIn(Widget screen) async {
    if (!await requireSignIn(context) || !mounted) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Talents Locaux'),
        actions: [
          IconButton(
            icon: const Icon(Icons.chat),
            tooltip: 'Conversations',
            onPressed: () => _openSignedIn(const ConversationsScreen()),
          ),
          StreamBuilder<User?>(
            stream: _user,
            builder: (context, snapshot) {
              const icon = Icon(Icons.account_circle);
              if (snapshot.data == null) {
                return IconButton(
                  icon: icon,
                  tooltip: 'Se connecter',
                  onPressed: () => requireSignIn(context),
                );
              }
              return PopupMenuButton<void>(
                icon: icon,
                tooltip: 'Compte',
                itemBuilder: (_) => [
                  PopupMenuItem(
                    onTap: () => context.read<AuthService>().signOut(),
                    child: const Text('Se déconnecter'),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _category,
                    isExpanded: true,
                    items: [
                      for (final category in ['Tous', ...talentCategories])
                        DropdownMenuItem(
                            value: category, child: Text(category)),
                    ],
                    onChanged: (value) => setState(() => _category = value!),
                    decoration: const InputDecoration(
                      labelText: 'Catégorie',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      labelText: 'Ville',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.location_on),
                    ),
                    onChanged: (value) => setState(() => _city = value),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Talent>>(
              stream: _talents,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Impossible de charger les annonces.'),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final talents = filterTalents(
                  snapshot.data!,
                  category: _category,
                  city: _city,
                );
                if (talents.isEmpty) {
                  return const Center(child: Text('Aucun talent trouvé'));
                }
                return ListView.builder(
                  // Le bouton flottant ne doit pas masquer la dernière annonce.
                  padding: const EdgeInsets.only(bottom: 80),
                  itemCount: talents.length,
                  itemBuilder: (context, index) {
                    final talent = talents[index];
                    return TalentCard(
                      talent: talent,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TalentDetailScreen(talent: talent),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Publier une annonce',
        onPressed: () => _openSignedIn(const CreateTalentScreen()),
        child: const Icon(Icons.add),
      ),
    );
  }
}
