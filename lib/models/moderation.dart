import 'package:cloud_firestore/cloud_firestore.dart';

/// Les noms sont enregistrés tels quels, et contrôlés par firestore.rules.
enum SanctionStatus { warned, hidden, banned }

/// Sanction en cours contre un compte.
class Sanction {
  final String uid;
  final String name;
  final SanctionStatus status;

  /// Un des reportReasons.
  final String reason;
  final String note;

  /// La fiche était-elle visible avant ? Pour la rendre comme avant.
  final bool wasVisible;

  Sanction.fromMap(this.uid, Map<String, dynamic> map)
      : name = map['name'] ?? '',
        status = SanctionStatus.values.byName(map['status']),
        reason = map['reason'] ?? '',
        note = map['note'] ?? '',
        wasVisible = map['wasVisible'] ?? false;
}

class Report {
  final String id;
  final String profileUid;
  final String? reviewUid;

  /// Concerne la demande « Je cherche » du compte, pas sa fiche.
  final bool isRequest;
  final String reason;
  final DateTime createdAt;

  Report.fromMap(this.id, Map<String, dynamic> map)
      : profileUid = map['profileUid'] ?? '',
        reviewUid = map['reviewUid'],
        isRequest = map['request'] == true,
        reason = map['reason'] ?? '',
        createdAt =
            (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
}

enum LogAction {
  warned,
  hidden,
  banned,
  lifted,
  edited,
  profileDeleted,
  postDeleted,
  reviewDeleted,
  requestDeleted,
  reportClosed,
  verified,
  unverified,
  featured,
  unfeatured,
}

class LogEntry {
  final String name;
  final LogAction action;
  final String reason;
  final String note;
  final DateTime at;

  LogEntry.fromMap(Map<String, dynamic> map)
      : name = map['name'] ?? '',
        action = LogAction.values.byName(map['action']),
        reason = map['reason'] ?? '',
        note = map['note'] ?? '',
        at = (map['at'] as Timestamp?)?.toDate() ?? DateTime.now();
}
