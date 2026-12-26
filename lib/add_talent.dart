import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AddTalentPage extends StatelessWidget {
  final TextEditingController skillController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();

  AddTalentPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajouter un Talent'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: <Widget>[
            TextField(
              controller: skillController,
              decoration: const InputDecoration(labelText: 'Compétence'),
            ),
            TextField(
              controller: descriptionController,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            ElevatedButton(
              onPressed: () async {
                await FirebaseFirestore.instance.collection('talents').add({
                  'skill': skillController.text,
                  'description': descriptionController.text,
                  'timestamp': FieldValue.serverTimestamp(),
                });
                Navigator.pop(context);
              },
              child: const Text('Publier'),
            ),
          ],
        ),
      ),
    );
  }
}
