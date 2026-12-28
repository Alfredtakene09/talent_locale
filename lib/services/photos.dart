import 'dart:async';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:talents_local/models/account.dart';
import 'package:talents_local/services/photo_metadata.dart';

/// Même limite que firestore.rules : un document Firestore fait 1 Mo au plus.
const maxPhotoBytes = 700 * 1024;

const _timeout = Duration(seconds: 30);

/// Choix, envoi et affichage des photos, rangées dans Firestore.
// shortcut: 1 Go et 10 Go de téléchargement par mois gratuits, passer à Storage
// au-delà de quelques milliers de photos
class Photos {
  final FirebaseFirestore _firestore;

  Photos({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Photos choisies dans le téléphone, déjà réduites.
  Future<List<Uint8List>> pick(int limit) async {
    const side = 1080.0, quality = 60;
    final picker = ImagePicker();
    final List<XFile> files;
    if (limit == 1) {
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: side,
        maxHeight: side,
        imageQuality: quality,
      );
      files = [if (file != null) file];
    } else {
      files = await picker.pickMultiImage(
        limit: limit,
        maxWidth: side,
        maxHeight: side,
        imageQuality: quality,
      );
    }
    // Certaines versions d'Android ignorent la limite.
    return Future.wait(files
        .take(limit)
        .map((file) async => withoutMetadata(await file.readAsBytes())));
  }

  // Une transaction échoue hors ligne, alors qu'une écriture simple attendrait
  // puis partirait plus tard.
  Future<void> upload(String path, Uint8List bytes) =>
      _firestore.runTransaction((transaction) async {
        final photo = _firestore.doc(path);
        final account = await transaction.get(_accountOf(photo));
        // Déjà envoyée, si la réponse de la première tentative s'est perdue.
        if ((await transaction.get(photo)).exists) return;
        transaction.set(photo, {
          'bytes': Blob(bytes),
          'createdAt': FieldValue.serverTimestamp(),
        });
        countContent(transaction, account, photo, 1);
      }).timeout(const Duration(seconds: 90));

  /// Le compte à qui appartient `profiles/{uid}/photos/{id}`.
  DocumentReference<Map<String, dynamic>> _accountOf(DocumentReference photo) =>
      _firestore.doc('accounts/${photo.parent.parent!.id}');

  Future<void> delete(String path) =>
      _firestore.runTransaction((transaction) async {
        final photo = _firestore.doc(path);
        final account = await transaction.get(_accountOf(photo));
        if (!(await transaction.get(photo)).exists) return;
        transaction.delete(photo);
        countContent(transaction, account, photo, -1);
      }).timeout(_timeout);

  Future<void> deleteAll(String uid) async {
    final photos = _firestore.collection('profiles/$uid/photos').limit(10);
    while (true) {
      // Par petits lots : lire la liste télécharge aussi les images.
      final batch = await photos
          .get(const GetOptions(source: Source.server))
          .timeout(_timeout);
      if (batch.docs.isEmpty) return;
      for (final photo in batch.docs) {
        await delete(photo.reference.path);
      }
    }
  }

  /// [width] : largeur de décodage, pour ménager la mémoire du téléphone.
  ImageProvider image(String path, {int? width}) => ResizeImage.resizeIfNeeded(
      width, null, _FirestoreImage(_firestore.doc(path)));
}

/// Une photo ne change jamais : la copie gardée par Firestore sur le téléphone
/// suffit, sans réseau ni lecture facturée.
class _FirestoreImage extends ImageProvider<_FirestoreImage> {
  const _FirestoreImage(this.doc);
  final DocumentReference<Map<String, dynamic>> doc;

  @override
  Future<_FirestoreImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
          _FirestoreImage key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(
        codec: _load(decode),
        scale: 1,
        debugLabel: doc.path,
      );

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    try {
      final photo = await _read(Source.cache) ?? await _read(Source.server);
      if (photo == null) throw StateError('Photo absente : ${doc.path}');
      return await decode(await ui.ImmutableBuffer.fromUint8List(photo));
    } catch (_) {
      // Sinon l'échec resterait en mémoire et la photo ne reviendrait pas.
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(this));
      rethrow;
    }
  }

  Future<Uint8List?> _read(Source source) async {
    try {
      final photo = await doc.get(GetOptions(source: source)).timeout(_timeout);
      return (photo.data()?['bytes'] as Blob?)?.bytes;
    } on FirebaseException {
      // Pas encore sur le téléphone.
      if (source == Source.cache) return null;
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is _FirestoreImage && other.doc == doc;

  @override
  int get hashCode => doc.hashCode;
}
