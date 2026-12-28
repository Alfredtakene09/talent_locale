import 'package:cloud_firestore/cloud_firestore.dart';

/// Version des règles d'utilisation à accepter avant de publier.
const termsVersion = 1;

/// Partie privée d'un compte. Son compteur est contrôlé par firestore.rules.
class Account {
  final bool acceptedTerms;

  /// Suppression du compte commencée : il ne peut plus publier.
  final bool closed;

  Account.fromMap(Map<String, dynamic>? map)
      : acceptedTerms = (map?['terms'] ?? 0) >= termsVersion,
        closed = map?['closed'] ?? false;
}

/// Compte dans [transaction] un ajout ([step] 1) ou un retrait (-1) de
/// l'activité ou de la photo [content]. Les règles refusent l'un sans l'autre.
void countContent(
    Transaction transaction,
    DocumentSnapshot<Map<String, dynamic>> account,
    DocumentReference content,
    int step) {
  final kind = content.parent.id;
  final count = (account.data()?[kind] ?? 0) + step;
  transaction.set(
    account.reference,
    {kind: count < 0 ? 0 : count, 'last': '$kind/${content.id}'},
    SetOptions(merge: true),
  );
}
