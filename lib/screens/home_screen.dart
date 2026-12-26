import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/models/talent.dart';
import 'package:talents_local/services/talent_service.dart';
import 'package:talents_local/widgets/talent_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedCategory = 'Tous';
  String _selectedLocation = 'Tous';
  final List<String> _categories = [
    'Tous',
    'Musique',
    'Artisanat',
    'Cuisine',
    'Danse',
    'Photographie',
    'Design',
    'Autre'
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Talents Locaux'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              // TODO: Implémenter la recherche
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
                    value: _selectedCategory,
                    items: _categories.map((String category) {
                      return DropdownMenuItem<String>(
                        value: category,
                        child: Text(category),
                      );
                    }).toList(),
                    onChanged: (String? newValue) {
                      setState(() {
                        _selectedCategory = newValue!;
                      });
                    },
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
                      labelText: 'Localisation',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.location_on),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _selectedLocation = value;
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Talent>>(
              stream: _selectedCategory == 'Tous'
                  ? context.read<TalentService>().getAllTalents()
                  : context
                      .read<TalentService>()
                      .getTalentsByCategory(_selectedCategory),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Erreur: ${snapshot.error}'),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final talents = snapshot.data ?? [];

                if (talents.isEmpty) {
                  return const Center(
                    child: Text('Aucun talent trouvé'),
                  );
                }

                return ListView.builder(
                  itemCount: talents.length,
                  itemBuilder: (context, index) {
                    final talent = talents[index];
                    return TalentCard(talent: talent);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // TODO: Naviguer vers l'écran de création de talent
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
