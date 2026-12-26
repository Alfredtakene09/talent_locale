import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:talents_local/models/talent.dart';

class TalentService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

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

  // Supprimer un talent
  Future<void> deleteTalent(String talentId) async {
    await _firestore.collection('talents').doc(talentId).delete();
  }
}
