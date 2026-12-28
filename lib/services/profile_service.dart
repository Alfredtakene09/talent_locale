import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:talents_local/models/account.dart';
import 'package:talents_local/models/moderation.dart';
import 'package:talents_local/models/post.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/models/review.dart';
import 'package:talents_local/models/talent_request.dart';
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

  DocumentReference<Map<String, dynamic>> _account(String uid) =>
      _firestore.doc('accounts/$uid');

  /// L'état réel, demandé au serveur avant de publier.
  Future<(Account, Sanction?)> status(String uid) async {
    const server = GetOptions(source: Source.server);
    final (account, sanction) = await (
      _account(uid).get(server),
      _firestore.doc('moderation/$uid').get(server),
    ).wait.timeout(_timeout);
    return (
      Account.fromMap(account.data()),
      sanction.data() == null ? null : Sanction.fromMap(uid, sanction.data()!),
    );
  }

  Stream<Sanction?> sanction(String uid) => _firestore
      .doc('moderation/$uid')
      .snapshots()
      .map((d) => d.data() == null ? null : Sanction.fromMap(uid, d.data()!));

  // Une transaction échoue hors ligne au lieu d'attendre sans rien dire.
  Future<void> acceptTerms(String uid) =>
      _firestore.runTransaction((transaction) async {
        transaction.set(
            _account(uid),
            {'terms': termsVersion, 'termsAt': FieldValue.serverTimestamp()},
            SetOptions(merge: true));
      }).timeout(_timeout);

  /// Fiches visibles de [country], ou du monde entier.
  // shortcut: les 300 plus récentes, paginer quand un pays les dépasse
  Stream<List<Profile>> visibleProfiles({String? country}) => _visible(country)
      .limit(300)
      .snapshots()
      .map((s) => [for (final d in s.docs) Profile.fromMap(d.id, d.data())]);

  Query<Map<String, dynamic>> _visible(String? country) {
    var query =
        _firestore.collection('profiles').where('visible', isEqualTo: true);
    if (country != null) query = query.where('country', isEqualTo: country);
    return query.orderBy('updatedAt', descending: true);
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

  /// Dernières activités des talents actifs récemment dans [country], ou de
  /// [uids]. Publier met à jour la fiche : les plus actifs viennent en tête.
  // shortcut: 20 talents et 3 activités chacun, paginer si le fil paraît court
  Future<List<(Profile, Post)>> news(
      {String? country, Iterable<String>? uids}) async {
    const talents = 20, each = 3;
    final List<Profile> profiles;
    if (uids != null) {
      profiles = filterProfiles(await profilesOf(uids)).take(talents).toList();
    } else {
      final found =
          await _visible(country).limit(talents).get().timeout(_timeout);
      profiles = [for (final d in found.docs) Profile.fromMap(d.id, d.data())];
    }
    final lists = await Future.wait([
      for (final profile in profiles)
        _posts(profile.uid)
            .orderBy('createdAt', descending: true)
            .limit(each)
            .get()
            .then((s) => [
                  for (final d in s.docs)
                    (profile, Post.fromMap(d.id, d.data()))
                ])
            // Fiche masquée entre-temps.
            .catchError((Object _) => <(Profile, Post)>[],
                test: (e) =>
                    e is FirebaseException && e.code == 'permission-denied'),
    ]).timeout(_timeout);
    return [for (final list in lists) ...list]
      ..sort((a, b) => b.$2.createdAt.compareTo(a.$2.createdAt));
  }

  DocumentReference<Map<String, dynamic>> _request(String uid) =>
      _firestore.doc('requests/$uid');

  /// Demandes récentes de [country], ou du monde entier.
  // shortcut: les 100 plus récentes, paginer quand un pays les dépasse
  Stream<List<TalentRequest>> requests({String? country}) {
    Query<Map<String, dynamic>> query = _firestore.collection('requests');
    if (country != null) query = query.where('country', isEqualTo: country);
    return query
        .where('createdAt',
            isGreaterThan: Timestamp.fromDate(
                DateTime.now().subtract(const Duration(days: requestDays))))
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((s) =>
            [for (final d in s.docs) TalentRequest.fromMap(d.id, d.data())]);
  }

  Stream<TalentRequest?> request(String uid) => _request(uid).snapshots().map(
      (d) => d.data() == null ? null : TalentRequest.fromMap(d.id, d.data()!));

  /// Demande de [uid], même ancienne, demandée au serveur avant de la modifier.
  Future<TalentRequest?> myRequest(String uid) async {
    final doc = await _request(uid)
        .get(const GetOptions(source: Source.server))
        .timeout(_timeout);
    return doc.data() == null ? null : TalentRequest.fromMap(uid, doc.data()!);
  }

  /// Publie la demande, ou remplace la précédente.
  Future<void> saveRequest(TalentRequest request) =>
      _firestore.runTransaction((transaction) async {
        transaction.set(_request(request.uid), {
          'name': request.name,
          'text': request.text,
          'category': request.category,
          'country': request.country,
          'province': request.province,
          'city': request.city,
          if (request.whatsapp != null) 'whatsapp': request.whatsapp,
          if (request.phone != null) 'phone': request.phone,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }).timeout(_timeout);

  Future<void> deleteRequest(String uid) =>
      _firestore.runTransaction((transaction) async {
        transaction.delete(_request(uid));
      }).timeout(_timeout);

  CollectionReference<Map<String, dynamic>> _likes(String by) =>
      _account(by).collection('likes');

  Future<bool> isLiked(String by, String uid, String postId) async =>
      (await _likes(by).doc('${uid}_$postId').get().timeout(_timeout)).exists;

  /// Le total de l'activité change avec : les règles refusent l'un sans
  /// l'autre.
  Future<void> setLiked(String by, String uid, String postId, bool liked) =>
      _firestore.runTransaction((transaction) async {
        final like = _likes(by).doc('${uid}_$postId');
        if ((await transaction.get(like)).exists == liked) return;
        if (liked) {
          transaction.set(like, {
            'profileUid': uid,
            'postId': postId,
            'at': FieldValue.serverTimestamp(),
          });
        } else {
          transaction.delete(like);
        }
        transaction.update(_posts(uid).doc(postId),
            {'likes': FieldValue.increment(liked ? 1 : -1)});
      }).timeout(_timeout);

  Future<void> _deleteLikes(String by) async {
    final likes = await _likes(by)
        .get(const GetOptions(source: Source.server))
        .timeout(_timeout);
    for (final like in likes.docs) {
      try {
        await setLiked(by, like['profileUid'], like['postId'], false);
      } on FirebaseException catch (e) {
        // Activité effacée, donc plus de total : comme pour un avis.
        if (e.code != 'not-found' && e.code != 'permission-denied') rethrow;
        await like.reference.delete().timeout(_timeout);
      }
    }
  }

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

  /// Lu seulement par l'administrateur. Recommencer remplace le précédent.
  Future<void> report(String reporterUid, String uid, String reason,
      {String? reviewUid, bool request = false}) {
    final id = [
      reporterUid,
      uid,
      if (reviewUid != null) reviewUid,
      if (request) 'request',
    ].join('_');
    return _firestore.runTransaction((transaction) async {
      transaction.set(_firestore.doc('reports/$id'), {
        'reporterUid': reporterUid,
        'profileUid': uid,
        'reason': reason,
        if (reviewUid != null) 'reviewUid': reviewUid,
        if (request) 'request': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }).timeout(_timeout);
  }

  /// À garder pour toutes les tentatives d'une même activité : voir [addPost].
  String newId() => _firestore.collection('profiles').doc().id;

  /// Crée ou modifie la fiche. [newPhoto] remplace la photo actuelle ; si elle
  /// ne part pas, le reste est enregistré quand même et le résultat est false.
  // Les transactions échouent hors ligne, alors qu'une écriture simple
  // attendrait puis partirait plus tard.
  Future<bool> saveProfile(Profile profile, {Uint8List? newPhoto}) async {
    final doc = _doc(profile.uid);
    final optional = {
      'photoPath': profile.photoPath,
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
          // Le badge vaut pour un nom contrôlé : voir firestore.rules.
          if (current.data()!['name'] != profile.name)
            'verified': FieldValue.delete(),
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
    if (oldPhoto != null && oldPhoto != profile.photoPath) {
      await _discard([oldPhoto!]);
    }
    if (newPhoto == null) return true;
    // Après la fiche : les règles refusent une photo sans fiche.
    final path = 'profiles/${profile.uid}/photos/${newId()}';
    try {
      await _photos.upload(path, newPhoto);
      await _firestore.runTransaction((transaction) async {
        await transaction.get(doc);
        transaction.update(doc, {'photoPath': path});
      }).timeout(_timeout);
    } catch (e) {
      debugPrint('Photo non envoyée : $e');
      return false;
    }
    if (profile.photoPath != null) await _discard([profile.photoPath!]);
    return true;
  }

  Future<void> setVisible(String uid, bool visible) =>
      _firestore.runTransaction((transaction) async {
        final doc = _doc(uid);
        await transaction.get(doc);
        transaction.update(doc, {'visible': visible});
      }).timeout(_timeout);

  Future<void> setAvailability(String uid, Availability availability) =>
      _firestore.runTransaction((transaction) async {
        final doc = _doc(uid);
        await transaction.get(doc);
        transaction.update(doc, {'availability': availability.name});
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
        final account = await transaction.get(_account(uid));
        transaction.set(post, {
          'text': text,
          'photoPaths': paths,
          if (videoUrl != null) 'videoUrl': videoUrl,
          'createdAt': FieldValue.serverTimestamp(),
        });
        countContent(transaction, account, post, 1);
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

  Future<void> _deletePostDoc(String uid, String id) =>
      _firestore.runTransaction((transaction) async {
        final doc = _posts(uid).doc(id);
        final account = await transaction.get(_account(uid));
        if (!(await transaction.get(doc)).exists) return;
        transaction.delete(doc);
        countContent(transaction, account, doc, -1);
      }).timeout(_timeout);

  Future<void> deletePost(String uid, Post post) async {
    await _deletePostDoc(uid, post.id);
    await _discard(post.photoPaths);
  }

  /// Efface le contenu d'un compte avant le compte lui-même : fiche, photos,
  /// activités, « j'aime », demande, avis donnés ou reçus. Peut être relancé après un échec.
  Future<void> deleteAll(String uid) async {
    final given = await _firestore
        .collectionGroup('reviews')
        .where('authorUid', isEqualTo: uid)
        .get(const GetOptions(source: Source.server))
        .timeout(_timeout);
    for (final review in given.docs) {
      await deleteReview(review.reference.parent.parent!.id, uid);
    }
    await _deleteLikes(uid);
    await deleteRequest(uid);
    await deleteProfile(uid, closeAccount: true);
  }

  /// Efface une fiche, ses photos, ses activités et ses avis reçus. Le talent
  /// doit fermer son compte en même temps ; l'administrateur, non.
  Future<void> deleteProfile(String uid, {bool closeAccount = false}) async {
    final posts = await _posts(uid)
        .get(const GetOptions(source: Source.server))
        .timeout(_timeout);
    for (final post in posts.docs) {
      await _deletePostDoc(uid, post.id);
    }
    await _firestore.runTransaction((transaction) async {
      if (closeAccount) {
        transaction.set(
            _account(uid), {'closed': true}, SetOptions(merge: true));
      }
      transaction.delete(_doc(uid));
    }).timeout(_timeout);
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
