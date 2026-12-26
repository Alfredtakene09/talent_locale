import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:talents_local/models/conversation.dart';
import 'package:talents_local/models/message.dart';

String chatRoomId(String a, String b) => ([a, b]..sort()).join('_');

class ChatService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  ChatService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _room(String otherUserId) =>
      _firestore
          .collection('chat_rooms')
          .doc(chatRoomId(_auth.currentUser!.uid, otherUserId));

  /// Du plus récent au plus ancien.
  Stream<List<Message>> getMessages(String otherUserId) {
    return _room(otherUserId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Message.fromMap(doc.data())).toList());
  }

  Future<void> sendMessage(String receiverId, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final senderId = _auth.currentUser!.uid;
    final room = _room(receiverId);
    final batch = _firestore.batch()
      ..set(room, {
        'participants': [senderId, receiverId]..sort(),
        'lastMessage': trimmed,
        'updatedAt': FieldValue.serverTimestamp(),
      })
      ..set(room.collection('messages').doc(), {
        'senderId': senderId,
        'receiverId': receiverId,
        'text': trimmed,
        'timestamp': FieldValue.serverTimestamp(),
      });
    await batch.commit();
  }

  /// La plus récente d'abord ; triées ici pour éviter un index Firestore.
  Stream<List<Conversation>> getConversations() {
    final uid = _auth.currentUser!.uid;
    return _firestore
        .collection('chat_rooms')
        .where('participants', arrayContains: uid)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Conversation.fromMap(doc.data(), uid))
            .toList()
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)));
  }
}
