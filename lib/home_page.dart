import 'package:flutter/material.dart';
import 'add_talent.dart';
import 'search_talent.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Talents Locaux'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Text('Bienvenue sur le réseau social pour talents locaux!'),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => AddTalentPage()),
                );
              },
              child: const Text('Ajouter un Talent'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => SearchTalentPage()),
                );
              },
              child: const Text('Rechercher des Talents'),
            ),
          ],
        ),
      ),
    );
  }
}
