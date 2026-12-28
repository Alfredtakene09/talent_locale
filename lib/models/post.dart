import 'package:cloud_firestore/cloud_firestore.dart';

const maxPostPhotos = 5;

class Post {
  final String id;
  final String text;
  final List<String> photoPaths;
  final String? videoUrl;
  final int likes;
  final DateTime createdAt;

  Post({
    required this.id,
    required this.text,
    required this.photoPaths,
    required this.videoUrl,
    this.likes = 0,
    required this.createdAt,
  });

  factory Post.fromMap(String id, Map<String, dynamic> map) => Post(
        id: id,
        text: map['text'] ?? '',
        photoPaths: List<String>.from(map['photoPaths'] ?? []),
        videoUrl: map['videoUrl'],
        likes: map['likes'] ?? 0,
        // null tant que le serveur n'a pas fixé la date
        createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
}
