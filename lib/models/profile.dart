import 'package:cloud_firestore/cloud_firestore.dart';

// Mêmes listes dans firestore.rules, vérifiées par test/models_test.dart.
const talentCategories = [
  'Couture et mode',
  'Coiffure et beauté',
  'Cuisine et pâtisserie',
  'Musique',
  'Danse et théâtre',
  'Photo et vidéo',
  'Arts et design',
  'Artisanat',
  'Bâtiment et réparation',
  'Informatique',
  'Cours et formation',
  'Sport',
  'Autre',
];

const provinces = [
  'Barh el Gazel',
  'Batha',
  'Borkou',
  'Chari-Baguirmi',
  'Ennedi-Est',
  'Ennedi-Ouest',
  'Guéra',
  'Hadjer-Lamis',
  'Kanem',
  'Lac',
  'Logone Occidental',
  'Logone Oriental',
  'Mandoul',
  'Mayo-Kebbi Est',
  'Mayo-Kebbi Ouest',
  'Moyen-Chari',
  "N'Djamena",
  'Ouaddaï',
  'Salamat',
  'Sila',
  'Tandjilé',
  'Tibesti',
  'Wadi Fira',
];

/// Même liste dans firestore.rules.
const reportReasons = [
  'Faux numéro ou fausse identité',
  'Arnaque',
  'Contenu choquant',
  'Autre raison',
];

class Profile {
  final String uid;
  final String name;
  final String headline;
  final String category;
  final String province;
  final String city;
  final String bio;
  final String? photoPath;
  final String? whatsapp;
  final String? phone;
  final String? email;
  final bool visible;
  final int ratingCount;
  final int ratingSum;
  final DateTime updatedAt;

  Profile({
    required this.uid,
    required this.name,
    required this.headline,
    required this.category,
    required this.province,
    required this.city,
    required this.bio,
    this.photoPath,
    this.whatsapp,
    this.phone,
    this.email,
    this.visible = true,
    this.ratingCount = 0,
    this.ratingSum = 0,
    required this.updatedAt,
  });

  factory Profile.fromMap(String uid, Map<String, dynamic> map) => Profile(
        uid: uid,
        name: map['name'] ?? '',
        headline: map['headline'] ?? '',
        category: map['category'] ?? '',
        province: map['province'] ?? '',
        city: map['city'] ?? '',
        bio: map['bio'] ?? '',
        photoPath: map['photoPath'],
        whatsapp: map['whatsapp'],
        phone: map['phone'],
        email: map['email'],
        visible: map['visible'] ?? false,
        ratingCount: map['ratingCount'] ?? 0,
        ratingSum: map['ratingSum'] ?? 0,
        // null tant que le serveur n'a pas fixé la date
        updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );

  /// Moyenne des notes ; 0 sans avis.
  double get rating => ratingCount == 0 ? 0 : ratingSum / ratingCount;

  /// Trois notes moyennes d'office : un seul 5 ne dépasse pas vingt avis à 4,8.
  double get _rank => (ratingSum + 3 * 3) / (ratingCount + 3);

  /// Ville et province, écrite [provinceName] dans la langue de l'app.
  /// « N'Djamena » plutôt que « N'Djamena, N'Djamena ».
  String placeIn(String provinceName) =>
      _fold(city) == _fold(province) ? provinceName : '$city, $provinceName';

  String get initials => name
      .split(' ')
      .map((word) => RegExp(r'\p{L}', unicode: true).stringMatch(word))
      .nonNulls
      .take(2)
      .join()
      .toUpperCase();
}

enum ProfileSort { recent, rating, name }

const _accents = {
  'à': 'a', 'â': 'a', 'ä': 'a', 'ç': 'c', 'é': 'e', 'è': 'e', 'ê': 'e', //
  'ë': 'e', 'î': 'i', 'ï': 'i', 'ô': 'o', 'ö': 'o', 'ù': 'u', 'û': 'u',
  'ü': 'u', '’': "'",
};

String _fold(String text) => text.trim().toLowerCase().replaceAllMapped(
    RegExp('[${_accents.keys.join()}]'), (m) => _accents[m[0]]!);

/// Chaque mot de [query] doit se trouver dans la fiche.
List<Profile> filterProfiles(
  List<Profile> profiles, {
  String query = '',
  String? category,
  String? province,
  ProfileSort sort = ProfileSort.recent,
}) {
  final words = _fold(query).split(RegExp(r'\s+'));
  return profiles.where((p) {
    if (category != null && p.category != category) return false;
    if (province != null && p.province != province) return false;
    final text = _fold('${p.name} ${p.headline} ${p.city} ${p.bio}');
    return words.every(text.contains);
  }).toList()
    ..sort((a, b) => switch (sort) {
          ProfileSort.recent => b.updatedAt.compareTo(a.updatedAt),
          ProfileSort.rating => b._rank.compareTo(a._rank),
          ProfileSort.name => _fold(a.name).compareTo(_fold(b.name)),
        });
}
