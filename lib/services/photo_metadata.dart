import 'dart:typed_data';

/// Retire d'une photo JPEG ses métadonnées, dont la position GPS que le
/// sélecteur de photos recopie. Seule l'orientation est gardée.
Uint8List withoutMetadata(Uint8List jpeg) {
  final data = ByteData.sublistView(jpeg);
  if (jpeg.length < 4 || data.getUint16(0) != 0xFFD8) return jpeg;
  final kept = BytesBuilder();
  var orientation = 1;
  var at = 2;
  // Une suite de blocs « FF type longueur », jusqu'à l'image (FFDA).
  while (true) {
    if (at + 4 > jpeg.length || jpeg[at] != 0xFF) return jpeg;
    if (jpeg[at + 1] == 0xDA) break;
    final end = at + 2 + data.getUint16(at + 2);
    if (end > jpeg.length) return jpeg;
    if (jpeg[at + 1] == 0xE1) {
      orientation =
          _orientation(ByteData.sublistView(jpeg, at + 4, end)) ?? orientation;
    } else {
      kept.add(Uint8List.sublistView(jpeg, at, end));
    }
    at = end;
  }
  return (BytesBuilder()
        ..add([0xFF, 0xD8])
        ..add([if (orientation != 1) ..._orientationBlock(orientation)])
        ..add(kept.takeBytes())
        ..add(Uint8List.sublistView(jpeg, at)))
      .takeBytes();
}

/// Orientation (1 à 8) d'un bloc EXIF, ou null.
int? _orientation(ByteData exif) {
  const tiff = 6; // après « Exif\0\0 »
  if (exif.lengthInBytes < tiff + 10 || exif.getUint32(0) != 0x45786966) {
    return null;
  }
  final endian = exif.getUint16(tiff) == 0x4949 ? Endian.little : Endian.big;
  final start = tiff + exif.getUint32(tiff + 4, endian);
  if (start + 2 > exif.lengthInBytes) return null;
  final count = exif.getUint16(start, endian);
  for (var i = 0; i < count; i++) {
    final entry = start + 2 + i * 12;
    if (entry + 12 > exif.lengthInBytes) return null;
    if (exif.getUint16(entry, endian) == 0x0112) {
      final value = exif.getUint16(entry + 8, endian);
      return value >= 1 && value <= 8 ? value : null;
    }
  }
  return null;
}

List<int> _orientationBlock(int orientation) => [
      0xFF, 0xE1, 0, 34, //
      0x45, 0x78, 0x69, 0x66, 0, 0, // « Exif »
      0x4D, 0x4D, 0, 42, 0, 0, 0, 8, // en-tête TIFF
      0, 1, 0x01, 0x12, 0, 3, 0, 0, 0, 1, 0, orientation, 0, 0, // orientation
      0, 0, 0, 0, // fin
    ];
