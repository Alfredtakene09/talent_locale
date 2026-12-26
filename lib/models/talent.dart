class Talent {
  final String id;
  final String userId;
  final String title;
  final String description;
  final List<String> categories;
  final String location;
  final double rating;
  final List<String> images;
  final DateTime createdAt;
  final bool isAvailable;

  Talent({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.categories,
    required this.location,
    this.rating = 0.0,
    this.images = const [],
    required this.createdAt,
    this.isAvailable = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'description': description,
      'categories': categories,
      'location': location,
      'rating': rating,
      'images': images,
      'createdAt': createdAt.toIso8601String(),
      'isAvailable': isAvailable,
    };
  }

  factory Talent.fromMap(Map<String, dynamic> map) {
    return Talent(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      categories: List<String>.from(map['categories'] ?? []),
      location: map['location'] ?? '',
      rating: map['rating']?.toDouble() ?? 0.0,
      images: List<String>.from(map['images'] ?? []),
      createdAt:
          DateTime.parse(map['createdAt'] ?? DateTime.now().toIso8601String()),
      isAvailable: map['isAvailable'] ?? true,
    );
  }
}
