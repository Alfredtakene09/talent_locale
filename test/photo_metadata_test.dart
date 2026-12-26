import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:talents_local/services/photo_metadata.dart';

/// JPEG minimal : EXIF avec orientation et « position », puis l'image.
Uint8List jpeg(int orientation, {bool littleEndian = false}) {
  List<int> n(int value, int size) {
    final bytes = [
      for (var i = size - 1; i >= 0; i--) (value >> (8 * i)) & 0xFF
    ];
    return littleEndian ? bytes.reversed.toList() : bytes;
  }

  final exif = [
    ...ascii.encode('Exif'), 0, 0, //
    ...ascii.encode(littleEndian ? 'II' : 'MM'), ...n(42, 2), ...n(8, 4),
    ...n(1, 2),
    ...n(0x0112, 2), ...n(3, 2), ...n(1, 4), ...n(orientation, 2), ...n(0, 2),
    ...n(0, 4), ...ascii.encode('POSITION-GPS'),
  ];
  final length = exif.length + 2;
  return Uint8List.fromList([
    0xFF, 0xD8, //
    0xFF, 0xE1, length >> 8, length & 0xFF, ...exif,
    ...image,
  ]);
}

const image = [0xFF, 0xDB, 0, 4, 7, 7, 0xFF, 0xDA, 0, 2, 9, 9, 0xFF, 0xD9];

void main() {
  test('position retirée, orientation et image conservées', () {
    for (final littleEndian in [false, true]) {
      final clean = withoutMetadata(jpeg(6, littleEndian: littleEndian));
      expect(latin1.decode(clean), isNot(contains('POSITION-GPS')));
      expect(clean.sublist(clean.length - image.length), image);
      // Réécrite en gros-boutiste, relue par la même fonction.
      expect(withoutMetadata(clean), clean);
      expect(latin1.decode(clean), contains('\x01\x12\x00\x03'));
      expect(clean, contains(6));
    }
  });

  test('orientation normale : aucune donnée EXIF', () {
    expect(withoutMetadata(jpeg(1)), [0xFF, 0xD8, ...image]);
  });

  test('fichier inconnu ou tronqué : inchangé', () {
    for (final bytes in [
      <int>[],
      [0x89, 0x50, 0x4E, 0x47],
      jpeg(6).sublist(0, 20),
    ]) {
      final input = Uint8List.fromList(bytes);
      expect(withoutMetadata(input), input);
    }
  });
}
