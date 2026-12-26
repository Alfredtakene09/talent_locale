import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:talents_local/models/talent.dart';

class TalentService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Créer un nouveau talent
  Future<void> createTalent(Talent talent) async {
    await _firestore.collection('talents').doc(talent.id).set(talent.toMap());
  }

  // Récupérer tous les talents
  Stream<List<Talent>> getAllTalents() {
    return _firestore
        .collection('talents')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => Talent.fromMap({...doc.data(), 'id': doc.id}))
          .toList();
    });
  }

  // Récupérer les talents par catégorie
  Stream<List<Talent>> getTalentsByCategory(String category) {
    return _firestore
        .collection('talents')
        .where('categories', arrayContains: category)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => Talent.fromMap({...doc.data(), 'id': doc.id}))
          .toList();
    });
  }

  // Récupérer les talents par localisation
  Stream<List<Talent>> getTalentsByLocation(String location) {
    return _firestore
        .collection('talents')
        .where('location', isEqualTo: location)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => Talent.fromMap({...doc.data(), 'id': doc.id}))
          .toList();
    });
  }

  // Mettre à jour un talent
  Future<void> updateTalent(Talent talent) async {
    await _firestore
        .collection('talents')
        .doc(talent.id)
        .update(talent.toMap());
  }

  // Supprimer un talent
  Future<void> deleteTalent(String talentId) async {
    await _firestore.collection('talents').doc(talentId).delete();
  }

  // Ajouter une évaluation
  Future<void> addRating(String talentId, double rating) async {
    final talentDoc =
        await _firestore.collection('talents').doc(talentId).get();
    final currentRating = talentDoc.data()?['rating'] ?? 0.0;
    final newRating = (currentRating + rating) / 2;

    await _firestore.collection('talents').doc(talentId).update({
      'rating': newRating,
    });
  }
}
