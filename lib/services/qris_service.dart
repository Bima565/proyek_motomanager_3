import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Layanan terpusat untuk menyimpan & mengambil gambar QRIS pembayaran dari Cloud Firestore
/// (koleksi `settings`, dokumen `qris_pembayaran`).
class QrisService {
  static final QrisService _instance = QrisService._internal();
  factory QrisService() => _instance;

  QrisService._internal() {
    _listenFirestore();
  }

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Menyimpan string base64 gambar QRIS aktif secara real-time (null jika belum di-setup).
  final ValueNotifier<String?> qrisBase64Notifier = ValueNotifier<String?>(null);

  String? get qrisBase64 => qrisBase64Notifier.value;

  bool get hasQris =>
      qrisBase64Notifier.value != null && qrisBase64Notifier.value!.trim().isNotEmpty;

  void _listenFirestore() {
    try {
      _firestore
          .collection('settings')
          .doc('qris_pembayaran')
          .snapshots()
          .listen(
        (snapshot) {
          if (snapshot.exists && snapshot.data() != null) {
            final raw = snapshot.data()?['qris_base64']?.toString().trim();
            qrisBase64Notifier.value =
                (raw != null && raw.isNotEmpty) ? raw : null;
          } else {
            qrisBase64Notifier.value = null;
          }
        },
        onError: (err) {
          debugPrint('Firestore QRIS stream error: $err');
        },
      );
    } catch (e) {
      debugPrint('Firestore listen QRIS error: $e');
    }
  }

  static const int _maxDimension = 900;
  static const int _maxBytes = 400 * 1024; // ±400 KB agar tetap tajam & muat di Firestore

  static Uint8List _compressQrisSync(Uint8List input) {
    final img.Image? decoded = img.decodeImage(input);
    if (decoded == null) {
      throw Exception('Format gambar QRIS tidak didukung.');
    }

    img.Image resized = decoded;
    if (decoded.width > _maxDimension || decoded.height > _maxDimension) {
      if (decoded.width >= decoded.height) {
        resized = img.copyResize(
          decoded,
          width: _maxDimension,
          interpolation: img.Interpolation.linear,
        );
      } else {
        resized = img.copyResize(
          decoded,
          height: _maxDimension,
          interpolation: img.Interpolation.linear,
        );
      }
    }

    int quality = 88;
    Uint8List bytes = Uint8List.fromList(
      img.encodeJpg(resized, quality: quality),
    );
    while (bytes.lengthInBytes > _maxBytes && quality > 45) {
      quality -= 10;
      bytes = Uint8List.fromList(img.encodeJpg(resized, quality: quality));
    }
    return bytes;
  }

  /// Kompres dan simpan QRIS baru ke Firestore (khusus Superadmin).
  Future<void> updateQrisImage(Uint8List rawBytes, {String? updatedBy}) async {
    final Uint8List compressed = await compute(_compressQrisSync, rawBytes);
    final String base64Str = base64Encode(compressed);

    await _firestore.collection('settings').doc('qris_pembayaran').set({
      'qris_base64': base64Str,
      'updated_at': FieldValue.serverTimestamp(),
      if (updatedBy != null && updatedBy.trim().isNotEmpty)
        'updated_by': updatedBy.trim(),
    }, SetOptions(merge: true));

    qrisBase64Notifier.value = base64Str;
  }

  /// Hapus QRIS dari Firestore.
  Future<void> clearQrisImage() async {
    await _firestore.collection('settings').doc('qris_pembayaran').set({
      'qris_base64': '',
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    qrisBase64Notifier.value = null;
  }

  static Uint8List? decodeBase64(String? data) {
    if (data == null) return null;
    final trimmed = data.trim();
    if (trimmed.isEmpty) return null;
    try {
      final raw = trimmed.contains(',')
          ? trimmed.substring(trimmed.indexOf(',') + 1)
          : trimmed;
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }
}
