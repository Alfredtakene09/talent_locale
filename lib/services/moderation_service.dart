import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:talents_local/models/moderation.dart';
import 'package:talents_local/models/post.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/models/talent_request.dart';
import 'package:talents_local/services/profile_service.dart';

/// Actions de l'administrateur. firestore.rules les refuse à tout autre compte.
class ModerationService {
  static const _timeout = Duration(seconds: 30);

  final ProfileService _profiles;
  final FirebaseFirestore _firestore;

  ModerationService(
      {required ProfileService profiles, FirebaseFirestore? firestore})
      : _profiles = profiles,
        _firestore = firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _sanction(String uid) =>
      _firestore.doc('moderation/$uid');

  DocumentReference<Map<String, dynamic>> _profile(String uid) =>
      _firestore.doc('profiles/$uid');

  // shortcut: les 200 plus récents partout, paginer si l'équipe grandit
  Stream<List<Report>> reports() => _firestore
      .collection('reports')
      .orderBy('createdAt', descending: true)
      .limit(200)
      .snapshots()
      .map((s) => [for (final d in s.docs) Report.fromMap(d.id, d.data())]);

  Stream<List<Sanction>> sanctions() => _firestore
      .collection('moderation')
      .orderBy('at', descending: true)
      .limit(200)
      .snapshots()
      .map((s) => [for (final d in s.docs) Sanction.fromMap(d.id, d.data())]);

  Stream<List<LogEntry>> log() => _firestore
      .collection('moderation_log')
      .orderBy('at', descending: true)
      .limit(200)
      .snapshots()
      .map((s) => [for (final d in s.docs) LogEntry.fromMap(d.data())]);

  /// Toutes les fiches, même masquées.
  Stream<List<Profile>> profiles() => _firestore
      .collection('profiles')
      .orderBy('updatedAt', descending: true)
      .limit(300)
      .snapshots()
      .map((s) => [for (final d in s.docs) Profile.fromMap(d.id, d.data())]);

  Map<String, dynamic> _entry(
          String adminUid, String uid, String name, LogAction action,
          {String reason = '', String note = ''}) =>
      {
        'uid': uid,
        'name': name,
        'action': action.name,
        'reason': reason,
        'note': note,
        'by': adminUid,
        'at': FieldValue.serverTimestamp(),
      };

  DocumentReference<Map<String, dynamic>> get _newEntry =>
      _firestore.collection('moderation_log').doc();

  /// Avertit, masque ou bannit. La fiche disparaît dans les deux derniers cas.
  Future<void> sanction(
          String adminUid, String uid, String name, SanctionStatus status,
          {required String reason, String note = ''}) =>
      _firestore.runTransaction((transaction) async {
        final old = (await transaction.get(_sanction(uid))).data();
        final current = (await transaction.get(_profile(uid))).data();
        final held = old != null && old['status'] != SanctionStatus.warned.name;
        final visible =
            held ? old['wasVisible'] == true : current?['visible'] == true;
        transaction.set(_sanction(uid), {
          'status': status.name,
          'reason': reason,
          'note': note,
          'name': name,
          'wasVisible': visible,
          'at': FieldValue.serverTimestamp(),
        });
        if (current != null) {
          transaction.update(_profile(uid),
              {'visible': status == SanctionStatus.warned && visible});
        }
        if (status == SanctionStatus.banned) {
          transaction.delete(_firestore.doc('requests/$uid'));
        }
        transaction.set(
            _newEntry,
            _entry(adminUid, uid, name, LogAction.values.byName(status.name),
                reason: reason, note: note));
      }).timeout(_timeout);

  /// Lève la sanction et rend la fiche comme avant.
  Future<void> lift(String adminUid, String uid) =>
      _firestore.runTransaction((transaction) async {
        final old = (await transaction.get(_sanction(uid))).data();
        final current = await transaction.get(_profile(uid));
        if (old == null) return;
        transaction.delete(_sanction(uid));
        if (current.exists && old['status'] != SanctionStatus.warned.name) {
          transaction
              .update(_profile(uid), {'visible': old['wasVisible'] == true});
        }
        transaction.set(
            _newEntry, _entry(adminUid, uid, old['name'], LogAction.lifted));
      }).timeout(_timeout);

  /// Range la fiche ailleurs. Le reste appartient au talent.
  Future<void> classify(String adminUid, Profile profile,
          {required String category,
          required String country,
          required String province}) =>
      _firestore.runTransaction((transaction) async {
        await transaction.get(_profile(profile.uid));
        transaction.update(_profile(profile.uid),
            {'category': category, 'country': country, 'province': province});
        transaction.set(_newEntry,
            _entry(adminUid, profile.uid, profile.name, LogAction.edited));
      }).timeout(_timeout);

  Future<void> _mark(String adminUid, Profile profile, String field,
          Object value, LogAction action) =>
      _firestore.runTransaction((transaction) async {
        await transaction.get(_profile(profile.uid));
        transaction.update(_profile(profile.uid), {field: value});
        transaction.set(
            _newEntry, _entry(adminUid, profile.uid, profile.name, action));
      }).timeout(_timeout);

  Future<void> setVerified(String adminUid, Profile profile, bool on) => _mark(
      adminUid,
      profile,
      'verified',
      on ? true : FieldValue.delete(),
      on ? LogAction.verified : LogAction.unverified);

  /// Talent de la semaine. Le dernier choisi remplace le précédent.
  Future<void> setFeatured(String adminUid, Profile profile, bool on) => _mark(
      adminUid,
      profile,
      'featuredAt',
      on ? FieldValue.serverTimestamp() : FieldValue.delete(),
      on ? LogAction.featured : LogAction.unfeatured);

  // Le journal d'abord : une suppression ne passe jamais inaperçue.
  Future<void> _record(
          String adminUid, String uid, String name, LogAction action) =>
      _firestore.runTransaction((transaction) async {
        transaction.set(_newEntry, _entry(adminUid, uid, name, action));
      }).timeout(_timeout);

  Future<void> deleteRequest(String adminUid, TalentRequest request) async {
    await _record(
        adminUid, request.uid, request.name, LogAction.requestDeleted);
    await _profiles.deleteRequest(request.uid);
  }

  Future<void> deletePost(String adminUid, Profile profile, Post post) async {
    await _record(adminUid, profile.uid, profile.name, LogAction.postDeleted);
    await _profiles.deletePost(profile.uid, post);
  }

  Future<void> deleteReview(
      String adminUid, Profile profile, String authorUid) async {
    await _record(adminUid, profile.uid, profile.name, LogAction.reviewDeleted);
    await _profiles.deleteReview(profile.uid, authorUid);
  }

  Future<void> deleteProfile(String adminUid, Profile profile) async {
    await _record(
        adminUid, profile.uid, profile.name, LogAction.profileDeleted);
    await _profiles.deleteProfile(profile.uid);
  }

  /// Retire un signalement traité.
  Future<void> closeReport(String adminUid, Report report, String name) =>
      _firestore.runTransaction((transaction) async {
        transaction.delete(_firestore.doc('reports/${report.id}'));
        transaction.set(
            _newEntry,
            _entry(adminUid, report.profileUid, name, LogAction.reportClosed,
                reason: report.reason));
      }).timeout(_timeout);
}
