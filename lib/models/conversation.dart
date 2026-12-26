import 'package:cloud_firestore/cloud_firestore.dart';

class Conversation {
  final String otherUserId;
  final String lastMessage;
  final DateTime updatedAt;

  Conversation({
    required this.otherUserId,
    required this.lastMessage,
    required this.updatedAt,
  });

  factory Conversation.fromMap(Map<String, dynamic> map, String currentUserId) {
    return Conversation(
      otherUserId: List<String>.from(map['participants'] ?? [])
          .firstWhere((id) => id != currentUserId, orElse: () => ''),
      lastMessage: map['lastMessage'] ?? '',
      // null tant que le serveur n'a pas fixé la date
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
