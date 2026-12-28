import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:talents_local/models/post.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/models/review.dart';
import 'package:talents_local/services/photos.dart';

class ProfileService {
  static const _timeout = Duration(seconds: 30);

  final FirebaseFirestore _firestore;
  final Photos _photos;

  ProfileService({required Photos photos, FirebaseFirestore? firestore})
      : _photos = photos,
        _firestore = firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _firestore.collection('profiles').doc(uid);

  CollectionReference<Map<String, dynamic>> _posts(String uid) =>
      _doc(uid).collection('posts');

  /// Fiches visibles de [country], ou du monde entier.
  // shortcut: les 300 plus récentes, paginer quand un pays les dépasse
  Stream<List<Profile>> visibleProfiles({String? country}) {
    var query =
        _firestore.collection('profiles').where('visible', isEqualTo: true);
    if (country != null) query = query.where('country', isEqualTo: country);
    return query
        .orderBy('updatedAt', descending: true)
        .limit(300)
        .snapshots()
        .map((s) => [for (final d in s.docs) Profile.fromMap(d.id, d.data())]);
  }

  /// Fiches de [uids] encore visibles, quel que soit leur pays.
  Future<List<Profile>> profilesOf(Iterable<String> uids) async {
    final profiles = await Future.wait([
      for (final uid in uids)
        _doc(uid)
            .get()
            .then<Profile?>((d) =>
                d.data() == null ? null : Profile.fromMap(d.id, d.data()!))
            // Fiche masquée ou supprimée : les règles refusent sa lecture.
            .catchError((Object _) => null,
                test: (e) =>
                    e is FirebaseException && e.code == 'permission-denied'),
    ]).timeout(_timeout);
    return [
      for (final p in profiles)
        if (p != null && p.visible) p
    ];
  }

  Stream<Profile?> profile(String uid) => _doc(uid)
      .snapshots()
      .map((d) => d.data() == null ? null : Profile.fromMap(d.id, d.data()!));

  Stream<List<Post>> posts(String uid) => _posts(uid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => [for (final d in s.docs) Post.fromMap(d.id, d.data())]);

  CollectionReference<Map<String, dynamic>> _reviews(String uid) =>
      _doc(uid).collection('reviews');

  Stream<List<Review>> reviews(String uid) => _reviews(uid)
      .orderBy('updatedAt', descending: true)
      .snapshots()
      .map((s) => [for (final d in s.docs) Review.fromMap(d.data())]);

  Future<Review?> review(String uid, String authorUid) async {
    final doc = await _reviews(uid)
        .doc(authorUid)
        .get(const GetOptions(source: Source.server))
        .timeout(_timeout);
    return doc.exists ? Review.fromMap(doc.data()!) : null;
  }

  /// Crée ou remplace l'avis de son auteur. Le total de la fiche change avec :
  /// les règles refusent l'un sans l'autre.
  Future<void> saveReview(String uid, Review review) =>
      _firestore.runTransaction((transaction) async {
        final doc = _reviews(uid).doc(review.authorUid);
        final old = (await transaction.get(doc)).data()?['rating'] as int?;
        transaction.set(doc, {
          'authorUid': review.authorUid,
          'authorName': review.authorName,
          'rating': review.rating,
          'text': review.text,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        transaction.update(_doc(uid), {
          'ratingCount': FieldValue.increment(old == null ? 1 : 0),
          'ratingSum': FieldValue.increment(review.rating - (old ?? 0)),
        });
      }).timeout(_timeout);

  Future<void> deleteReview(String uid, String authorUid) async {
    final doc = _reviews(uid).doc(authorUid);
    try {
      await _firestore.runTransaction((transaction) async {
        final old = (await transaction.get(doc)).data()?['rating'] as int?;
        if (old == null) return;
        transaction.delete(doc);
        transaction.update(_doc(uid), {
          'ratingCount': FieldValue.increment(-1),
          'ratingSum': FieldValue.increment(-old),
        });
      }).timeout(_timeout);
    } on FirebaseException catch (e) {
      // Fiche supprimée, donc plus de total : Firestore répond alors
      // permission-denied. Si elle existe, les règles refusent aussi ceci.
      if (e.code != 'not-found' && e.code != 'permission-denied') rethrow;
      await doc.delete().timeout(_timeout);
    }
  }

  /// Signalement anonyme, à lire dans la console Firebase.
  Future<void> report(String uid, String reason, {String? reviewUid}) =>
      _firestore.collection('reports').add({
        'profileUid': uid,
        'reason': reason,
        if (reviewUid != null) 'reviewUid': reviewUid,
        'createdAt': FieldValue.serverTimestamp(),
      }).timeout(_timeout);

  /// À garder pour toutes les tentatives d'une même activité : voir [addPost].
  String newId() => _firestore.collection('profiles').doc().id;

  /// Crée ou modifie la fiche. [newPhoto] remplace la photo actuelle ; si elle
  /// ne part pas, le reste est enregistré quand même et le résultat est false.
  // Les transactions échouent hors ligne, alors qu'une écriture simple
  // attendrait puis partirait plus tard.
  Future<bool> saveProfile(Profile profile, {Uint8List? newPhoto}) async {
    final doc = _doc(profile.uid);
    var photoPath = profile.photoPath;
    var photoSent = true;
    if (newPhoto != null) {
      final path = 'profiles/${profile.uid}/photos/${newId()}';
      try {
        await _photos.upload(path, newPhoto);
        photoPath = path;
      } catch (e) {
        debugPrint('Photo non envoyée : $e');
        photoSent = false;
      }
    }
    final optional = {
      'photoPath': photoPath,
      'whatsapp': profile.whatsapp,
      'phone': profile.phone,
      'email': profile.email,
    };
    String? oldPhoto;
    await _firestore.runTransaction((transaction) async {
      final current = await transaction.get(doc);
      final data = <String, dynamic>{
        'name': profile.name,
        'headline': profile.headline,
        'category': profile.category,
        'country': profile.country,
        'province': profile.province,
        'city': profile.city,
        'bio': profile.bio,
        'visible': profile.visible,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (current.exists) {
        oldPhoto = current.data()!['photoPath'];
        transaction.update(doc, {
          ...data,
          for (final MapEntry(:key, :value) in optional.entries)
            key: value ?? FieldValue.delete(),
        });
      } else {
        transaction.set(doc, {
          ...data,
          for (final MapEntry(:key, :value) in optional.entries)
            if (value != null) key: value,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    }).timeout(_timeout);
    if (oldPhoto != null && oldPhoto != photoPath) await _discard([oldPhoto!]);
    return photoSent;
  }

  Future<void> setVisible(String uid, bool visible) =>
      _firestore.runTransaction((transaction) async {
        final doc = _doc(uid);
        await transaction.get(doc);
        transaction.update(doc, {'visible': visible});
      }).timeout(_timeout);

  /// Publie une activité. Relancer avec le même [id] ne la publie pas deux
  /// fois, même si la réponse de la première tentative s'est perdue.
  Future<void> addPost(
    String uid, {
    required String id,
    required String text,
    List<Uint8List> photos = const [],
    String? videoUrl,
    void Function(int sent)? onPhotoSent,
  }) async {
    final paths = [
      for (var i = 0; i < photos.length; i++) 'profiles/$uid/photos/$id-$i',
    ];
    final post = _posts(uid).doc(id);
    try {
      for (final (i, photo) in photos.indexed) {
        await _photos.upload(paths[i], photo);
        onPhotoSent?.call(i + 1);
      }
      await _firestore.runTransaction((transaction) async {
        if ((await transaction.get(post)).exists) return;
        transaction.set(post, {
          'text': text,
          'photoPaths': paths,
          if (videoUrl != null) 'videoUrl': videoUrl,
          'createdAt': FieldValue.serverTimestamp(),
        });
        transaction
            .update(_doc(uid), {'updatedAt': FieldValue.serverTimestamp()});
      }).timeout(_timeout);
    } catch (_) {
      if (await _isPublished(post) == false) await _discard(paths);
      rethrow;
    }
  }

  /// null si le serveur ne répond pas : les photos sont alors gardées, car
  /// l'activité est peut-être publiée.
  Future<bool?> _isPublished(DocumentReference post) async {
    try {
      final doc = await post
          .get(const GetOptions(source: Source.server))
          .timeout(_timeout);
      return doc.exists;
    } catch (_) {
      return null;
    }
  }

  Future<void> deletePost(String uid, Post post) async {
    await _firestore.runTransaction((transaction) async {
      final doc = _posts(uid).doc(post.id);
      if (!(await transaction.get(doc)).exists) return;
      transaction.delete(doc);
    }).timeout(_timeout);
    await _discard(post.photoPaths);
  }

  /// Efface photos, activités, fiche et avis donnés ou reçus. Peut être relancé après un échec.
  Future<void> deleteAll(String uid) async {
    final given = await _firestore
        .collectionGroup('reviews')
        .where('authorUid', isEqualTo: uid)
        .get(const GetOptions(source: Source.server))
        .timeout(_timeout);
    for (final review in given.docs) {
      await deleteReview(review.reference.parent.parent!.id, uid);
    }
    final posts = await _posts(uid)
        .get(const GetOptions(source: Source.server))
        .timeout(_timeout);
    for (final post in posts.docs) {
      await post.reference.delete().timeout(_timeout);
    }
    await _doc(uid).delete().timeout(_timeout);
    // Après la fiche : les règles interdisent d'effacer un avis reçu avant.
    final received = await _reviews(uid)
        .get(const GetOptions(source: Source.server))
        .timeout(_timeout);
    for (final review in received.docs) {
      await review.reference.delete().timeout(_timeout);
    }
    await _photos.deleteAll(uid);
  }

  /// Une photo non effacée n'est plus affichée nulle part et partira avec le
  /// compte : ne pas faire échouer l'action de l'utilisateur pour elle.
  Future<void> _discard(List<String> paths) async {
    for (final path in paths) {
      try {
        await _photos.delete(path);
      } catch (e) {
        debugPrint('Photo non effacée : $e');
      }
    }
  }
}
