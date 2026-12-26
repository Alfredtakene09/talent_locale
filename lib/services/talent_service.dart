import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:talents_local/models/talent.dart';

class TalentService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  TalentService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  // shortcut: charge toutes les annonces, paginer au-delà de quelques centaines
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

  // Publier et supprimer passent par une transaction : hors ligne elle échoue,
  // alors qu'une écriture simple attendrait puis partirait plus tard.
  Future<void> createTalent({
    required String title,
    required String description,
    required String category,
    required String location,
  }) async {
    final doc = _firestore.collection('talents').doc();
    await _firestore.runTransaction((transaction) async {
      transaction.set(doc, {
        'userId': _auth.currentUser!.uid,
        'title': title.trim(),
        'description': description.trim(),
        'categories': [category],
        'location': location.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'isAvailable': true,
      });
    });
  }

  Future<void> deleteTalent(String talentId) async {
    final doc = _firestore.collection('talents').doc(talentId);
    await _firestore.runTransaction((transaction) async {
      transaction.delete(doc);
    });
  }
}
