import 'package:cloud_firestore/cloud_firestore.dart';

/// Une demande n'est plus montrée après ce délai.
const requestDays = 30;

/// « Je cherche… » : le besoin d'un client. Une seule par compte.
class TalentRequest {
  final String uid;
  final String name;
  final String text;
  final String category;
  final String country;
  final String province;
  final String city;
  final String? whatsapp;
  final String? phone;
  final DateTime createdAt;

  TalentRequest({
    required this.uid,
    required this.name,
    required this.text,
    required this.category,
    required this.country,
    required this.province,
    required this.city,
    this.whatsapp,
    this.phone,
    required this.createdAt,
  });

  factory TalentRequest.fromMap(String uid, Map<String, dynamic> map) =>
      TalentRequest(
        uid: uid,
        name: map['name'] ?? '',
        text: map['text'] ?? '',
        category: map['category'] ?? '',
        country: map['country'] ?? '',
        province: map['province'] ?? '',
        city: map['city'] ?? '',
        whatsapp: map['whatsapp'],
        phone: map['phone'],
        // null tant que le serveur n'a pas répondu.
        createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
}
