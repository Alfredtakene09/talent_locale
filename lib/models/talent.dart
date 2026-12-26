import 'package:cloud_firestore/cloud_firestore.dart';

const List<String> talentCategories = [
  'Musique',
  'Artisanat',
  'Cuisine',
  'Danse',
  'Photographie',
  'Design',
  'Autre',
];

class Talent {
  final String id;
  final String userId;
  final String title;
  final String description;
  final List<String> categories;
  final String location;
  final DateTime createdAt;
  final bool isAvailable;

  Talent({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.categories,
    required this.location,
    required this.createdAt,
    this.isAvailable = true,
  });

  factory Talent.fromMap(Map<String, dynamic> map) {
    return Talent(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      categories: List<String>.from(map['categories'] ?? []),
      location: map['location'] ?? '',
      // null tant que le serveur n'a pas fixé la date
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isAvailable: map['isAvailable'] ?? true,
    );
  }
}

List<Talent> filterTalents(
  List<Talent> talents, {
  String category = 'Tous',
  String city = '',
}) {
  final query = city.trim().toLowerCase();
  return talents
      .where((t) => category == 'Tous' || t.categories.contains(category))
      .where((t) => t.location.toLowerCase().contains(query))
      .toList();
}
