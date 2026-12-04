import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Utilitas untuk mengolah foto profil: kompresi, resize, dan encode/decode
/// base64 agar bisa disimpan di Firestore.
class ProfileImageService {
  ProfileImageService._();

  static const int _maxDimension = 512;
  static const int _maxBytes = 250 * 1024; // ±250 KB sebelum base64

  /// Kompres & perkecil gambar agar hemat penyimpanan Firestore.
  static Future<Uint8List> compress(Uint8List input) {
    return compute(_compressSync, input);
  }

  static Uint8List _compressSync(Uint8List input) {
    final img.Image? decoded = img.decodeImage(input);
    if (decoded == null) {
      throw Exception('Format gambar tidak didukung.');
    }

    final img.Image resized = _resize(decoded);

    int quality = 82;
    Uint8List bytes = Uint8List.fromList(
      img.encodeJpg(resized, quality: quality),
    );

    while (bytes.lengthInBytes > _maxBytes && quality > 40) {
      quality -= 10;
      bytes = Uint8List.fromList(img.encodeJpg(resized, quality: quality));
    }

    return bytes;
  }

  static img.Image _resize(img.Image source) {
    final int width = source.width;
    final int height = source.height;
    if (width <= _maxDimension && height <= _maxDimension) {
      return source;
    }
    if (width >= height) {
      return img.copyResize(
        source,
        width: _maxDimension,
        interpolation: img.Interpolation.linear,
      );
    }
    return img.copyResize(
      source,
      height: _maxDimension,
      interpolation: img.Interpolation.linear,
    );
  }

  static String toBase64(Uint8List bytes) => base64Encode(bytes);

  static Uint8List? fromBase64(String? data) {
    if (data == null) return null;
    final String value = data.trim();
    if (value.isEmpty) return null;
    try {
      final String raw =
          value.contains(',') ? value.substring(value.indexOf(',') + 1) : value;
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }
}
