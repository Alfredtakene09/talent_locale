import 'package:cloud_firestore/cloud_firestore.dart';

class Review {
  final String authorUid;
  final String authorName;
  final int rating;
  final String text;
  final DateTime updatedAt;

  Review({
    required this.authorUid,
    required this.authorName,
    required this.rating,
    this.text = '',
    required this.updatedAt,
  });

  factory Review.fromMap(Map<String, dynamic> map) => Review(
        authorUid: map['authorUid'] ?? '',
        authorName: map['authorName'] ?? '',
        rating: map['rating'] ?? 1,
        text: map['text'] ?? '',
        // null tant que le serveur n'a pas fixé la date
        updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
}
