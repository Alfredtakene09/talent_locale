import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:talents_local/services/photo_metadata.dart';

/// Même limite que storage.rules.
const maxPhotoBytes = 5 * 1024 * 1024;

/// Choix, envoi et affichage des photos.
class Photos {
  final FirebaseStorage _storage;
  final String _host;

  Photos({
    FirebaseStorage? storage,
    String host = 'https://firebasestorage.googleapis.com',
  })  : _storage = storage ?? FirebaseStorage.instance,
        _host = host;

  /// Photos choisies dans le téléphone, déjà réduites.
  Future<List<Uint8List>> pick(int limit) async {
    const side = 1600.0, quality = 80;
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

  Future<void> upload(String path, Uint8List bytes) async {
    final task = _storage
        .ref(path)
        .putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    await task.timeout(const Duration(seconds: 90), onTimeout: () {
      task.cancel();
      throw FirebaseException(plugin: 'firebase_storage', code: 'timeout');
    });
  }

  Future<void> delete(String path) async {
    try {
      await _storage.ref(path).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') rethrow;
    }
  }

  Future<void> deleteAll(String uid) async {
    final files = await _storage.ref('profiles/$uid').listAll();
    for (final file in files.items) {
      await delete(file.fullPath);
    }
  }

  /// [width] : largeur de décodage, pour ménager la mémoire du téléphone.
  ImageProvider image(String path, {int? width}) => ResizeImage.resizeIfNeeded(
        width,
        null,
        CachedNetworkImageProvider(
          '$_host/v0/b/${_storage.bucket}/o/${Uri.encodeComponent(path)}'
          '?alt=media',
        ),
      );
}
