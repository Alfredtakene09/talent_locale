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

/// Même liste dans firestore.rules.
enum Availability { available, busy, away }

class Profile {
  final String uid;
  final String name;
  final String headline;
  final String category;

  /// Code ISO 3166-1.
  final String country;

  /// Au Tchad, une des [provinces] ; ailleurs, texte libre.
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

  /// Identité contrôlée par l'administrateur.
  final bool verified;

  /// Choisi comme talent de la semaine à cette date.
  final DateTime? featuredAt;

  /// null : le talent n'a rien indiqué.
  final Availability? availability;
  final DateTime? createdAt;
  final DateTime updatedAt;

  Profile({
    required this.uid,
    required this.name,
    required this.headline,
    required this.category,
    required this.country,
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
    this.verified = false,
    this.featuredAt,
    this.availability,
    this.createdAt,
    required this.updatedAt,
  });

  factory Profile.fromMap(String uid, Map<String, dynamic> map) => Profile(
        uid: uid,
        name: map['name'] ?? '',
        headline: map['headline'] ?? '',
        category: map['category'] ?? '',
        // Les premières fiches, toutes au Tchad, n'avaient pas de pays.
        country: map['country'] ?? 'TD',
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
        verified: map['verified'] ?? false,
        featuredAt: (map['featuredAt'] as Timestamp?)?.toDate(),
        availability: Availability.values.asNameMap()[map['availability']],
        createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
        // null tant que le serveur n'a pas fixé la date
        updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );

  /// Moyenne des notes ; 0 sans avis.
  double get rating => ratingCount == 0 ? 0 : ratingSum / ratingCount;

  /// Trois notes moyennes d'office : un seul 5 ne dépasse pas vingt avis à 4,8.
  double get _rank => (ratingSum + 3 * 3) / (ratingCount + 3);

  /// Ville, province et pays éventuel, écrits dans la langue de l'app.
  /// « N'Djamena » plutôt que « N'Djamena, N'Djamena ».
  String placeIn(String provinceName, [String? countryName]) => [
        if (foldText(city) != foldText(province)) city,
        provinceName,
        if (countryName != null) countryName,
      ].join(', ');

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

/// Pour comparer sans accents ni majuscules.
String foldText(String text) => text.trim().toLowerCase().replaceAllMapped(
    RegExp('[${_accents.keys.join()}]'), (m) => _accents[m[0]]!);

/// Régions citées dans [profiles], une seule fois chacune.
List<String> regionsOf(List<Profile> profiles) =>
    {for (final p in profiles) foldText(p.province): p.province}.values.toList()
      ..sort((a, b) => foldText(a).compareTo(foldText(b)));

/// Le dernier talent mis en vedette, pendant une semaine.
Profile? featuredOf(List<Profile> profiles, DateTime now) {
  final recent = [
    for (final p in profiles)
      if (p.featuredAt != null && now.difference(p.featuredAt!).inDays < 7) p
  ]..sort((a, b) => b.featuredAt!.compareTo(a.featuredAt!));
  return recent.firstOrNull;
}

/// Inscrits depuis moins d'un mois, dix au plus. Vide s'il y en a moins de
/// trois : la rangée ne ferait que répéter la grille.
List<Profile> newcomersOf(List<Profile> profiles, DateTime now) {
  final recent = [
    for (final p in profiles)
      if (p.createdAt != null && now.difference(p.createdAt!).inDays < 30) p
  ]..sort((a, b) => b.createdAt!.compareTo(a.createdAt!));
  return recent.length < 3 ? [] : recent.take(10).toList();
}

/// Chaque mot de [query] doit se trouver dans la fiche.
List<Profile> filterProfiles(
  List<Profile> profiles, {
  String query = '',
  String? category,
  String? province,
  ProfileSort sort = ProfileSort.recent,
}) {
  final words = foldText(query).split(RegExp(r'\s+'));
  final region = province == null ? null : foldText(province);
  return profiles.where((p) {
    if (category != null && p.category != category) return false;
    if (region != null && foldText(p.province) != region) return false;
    final text = foldText('${p.name} ${p.headline} ${p.city} ${p.bio}');
    return words.every(text.contains);
  }).toList()
    ..sort((a, b) => switch (sort) {
          ProfileSort.recent => b.updatedAt.compareTo(a.updatedAt),
          ProfileSort.rating => b._rank.compareTo(a._rank),
          ProfileSort.name => foldText(a.name).compareTo(foldText(b.name)),
        });
}
