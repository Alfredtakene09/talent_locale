import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SearchTalentPage extends StatelessWidget {
  const SearchTalentPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rechercher des Talents'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('talents').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final talents = snapshot.data!.docs;

          return ListView.builder(
            itemCount: talents.length,
            itemBuilder: (context, index) {
              final talent = talents[index].data() as Map<String, dynamic>;
              return ListTile(
                title: Text(talent['skill']),
                subtitle: Text(talent['description']),
              );
            },
          );
        },
      ),
    );
  }
}
