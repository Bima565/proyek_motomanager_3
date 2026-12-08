import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'barang_service.dart';

class TransaksiItemModel {
  String id;
  String name;
  String category;
  String subInfo;
  int price;
  int quantity;
  bool isService;
  int? buyPrice;

  TransaksiItemModel({
    required this.id,
    required this.name,
    required this.category,
    required this.subInfo,
    required this.price,
    this.quantity = 1,
    required this.isService,
    this.buyPrice,
  });

  int get total => price * quantity;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'subInfo': subInfo,
      'price': price,
      'quantity': quantity,
      'isService': isService,
      if (buyPrice != null) 'buyPrice': buyPrice,
    };
  }

  factory TransaksiItemModel.fromMap(Map<String, dynamic> map) {
    return TransaksiItemModel(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      category: map['category']?.toString() ?? '',
      subInfo: map['subInfo']?.toString() ?? '',
      price: (map['price'] as num?)?.toInt() ?? 0,
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      isService: map['isService'] == true,
      buyPrice: (map['buyPrice'] ?? map['hargaBeli'] ?? map['modal'] as num?)?.toInt(),
    );
  }
}

class TransaksiPenjualanModel {
  final String id;
  final String code;
  final DateTime dateTime;
  final String customerName;
  final String vehicleInfo;
  final String policeNumber;
  final String customerPhone;
  final String kasirName;
  final List<TransaksiItemModel> items;
  final int totalBayar;
  final String paymentMethod; // 'Tunai' | 'QRIS' | 'Transfer'
  final int tunaiDiterima;
  final int kembalian;
  final String status;

  TransaksiPenjualanModel({
    required this.id,
    required this.code,
    required this.dateTime,
    required this.customerName,
    required this.vehicleInfo,
    this.policeNumber = '',
    this.customerPhone = '',
    required this.kasirName,
    required this.items,
    required this.totalBayar,
    required this.paymentMethod,
    int? tunaiDiterima,
    this.kembalian = 0,
    this.status = 'Lunas',
  }) : tunaiDiterima = tunaiDiterima ?? totalBayar;

  String get timeFormatted {
    final d = dateTime.day.toString().padLeft(2, '0');
    final m = dateTime.month.toString().padLeft(2, '0');
    final y = dateTime.year;
    final h = dateTime.hour.toString().padLeft(2, '0');
    final min = dateTime.minute.toString().padLeft(2, '0');
    return '$h:$min $d/$m/$y';
  }

  String get dateFormatted {
    final d = dateTime.day.toString().padLeft(2, '0');
    final m = dateTime.month.toString().padLeft(2, '0');
    final y = dateTime.year;
    return '$d/$m/$y';
  }

  String get notaTimeFormatted {
    final d = dateTime.day.toString().padLeft(2, '0');
    final m = dateTime.month.toString().padLeft(2, '0');
    final y = dateTime.year;
    final h = dateTime.hour.toString().padLeft(2, '0');
    final min = dateTime.minute.toString().padLeft(2, '0');
    return '$d/$m/$y • $h:$min WIB';
  }

  String get summaryServices {
    final services = items.map((i) => i.name).toList();
    if (services.isEmpty) return 'Transaksi Penjualan';
    return services.join(' + ');
  }

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'timestamp': Timestamp.fromDate(dateTime),
      'customerName': customerName,
      'vehicleInfo': vehicleInfo,
      'customerPhone': customerPhone,
      'kasirName': kasirName,
      'items': items.map((i) => i.toMap()).toList(),
      'totalBayar': totalBayar,
      'paymentMethod': paymentMethod,
      'status': status,
    };
  }

  factory TransaksiPenjualanModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final ts = data['timestamp'];
    DateTime dt;
    if (ts is Timestamp) {
      dt = ts.toDate().toLocal();
    } else if (ts is String) {
      dt = (DateTime.tryParse(ts) ?? DateTime.now()).toLocal();
    } else {
      dt = DateTime.now();
    }

    final rawItems = data['items'] as List<dynamic>? ?? [];
    final items = rawItems
        .map((i) => TransaksiItemModel.fromMap(Map<String, dynamic>.from(i as Map)))
        .toList();
    final total = (data['totalBayar'] as num?)?.toInt() ?? 0;

    return TransaksiPenjualanModel(
      id: doc.id,
      code: data['code']?.toString() ?? doc.id,
      dateTime: dt,
      customerName: data['customerName']?.toString() ?? '',
      vehicleInfo: data['vehicleInfo']?.toString() ?? '',
      policeNumber: data['policeNumber']?.toString() ?? '',
      customerPhone: data['customerPhone']?.toString() ?? '',
      kasirName: data['kasirName']?.toString() ?? 'Kasir',
      items: items,
      totalBayar: total,
      paymentMethod: data['paymentMethod']?.toString() ?? 'Tunai',
      tunaiDiterima: (data['tunaiDiterima'] as num?)?.toInt() ?? total,
      kembalian: (data['kembalian'] as num?)?.toInt() ?? 0,
      status: data['status']?.toString() ?? 'Lunas',
    );
  }
}

class TransaksiService {
  static final TransaksiService _instance = TransaksiService._internal();
  factory TransaksiService() => _instance;

  TransaksiService._internal() {
    _listenFirestore();
  }

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Reactive state notifier untuk list transaksi lokal (murni bersumber dari Cloud Firestore)
  final ValueNotifier<List<TransaksiPenjualanModel>> transactionsNotifier =
      ValueNotifier<List<TransaksiPenjualanModel>>([]);

  List<TransaksiPenjualanModel> get transactions => transactionsNotifier.value;

  void _listenFirestore() {
    try {
      _firestore
          .collection('transaksi_penjualan')
          .orderBy('timestamp', descending: true)
          .snapshots()
          .listen(
        (snapshot) {
          final firestoreList = snapshot.docs
              .map((doc) => TransaksiPenjualanModel.fromFirestore(doc))
              .toList();

          transactionsNotifier.value = firestoreList;
        },
        onError: (err) {
          debugPrint('Firestore transaksi stream offline/error: $err');
        },
      );
    } catch (e) {
      debugPrint('Firestore listen transaksi error: $e');
    }
  }

  /// Generate nomor kode transaksi baru
  String generateTrxCode() {
    final now = DateTime.now();
    final y = now.year.toString();
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    final count = transactions.length + 1;
    final seq = count.toString().padLeft(3, '0');
    return 'TRX-$y$m$d-$seq';
  }

  /// Simpan transaksi penjualan (baik 'Lunas' maupun 'Belum Selesai')
  Future<TransaksiPenjualanModel> saveTransaksi(TransaksiPenjualanModel trx) async {
    // 1. Simpan atau perbarui di reactive memory state
    final list = List<TransaksiPenjualanModel>.from(transactionsNotifier.value);
    final idx = list.indexWhere((t) => t.code == trx.code);
    if (idx >= 0) {
      list[idx] = trx;
    } else {
      list.insert(0, trx);
    }
    transactionsNotifier.value = list;

    // 2. Potong stok barang yang terjual jika statusnya 'Lunas'
    if (trx.status.toUpperCase() == 'LUNAS') {
      for (final item in trx.items) {
        if (!item.isService) {
          BarangService().adjustStock(item.name, -item.quantity);
        }
      }
    }

    // 3. Simpan secara asinkron ke Firestore
    try {
      await _firestore
          .collection('transaksi_penjualan')
          .doc(trx.code)
          .set(trx.toMap(), SetOptions(merge: true));
      return trx;
    } catch (e) {
      debugPrint('Firestore saveTransaksi failed (local saved): $e');
      return trx;
    }
  }

  /// Simpan draft transaksi (FR kasir draft)
  Future<void> saveDraft({
    required String code,
    required String customerName,
    required String vehicleInfo,
    required String customerPhone,
    required List<TransaksiItemModel> items,
    required String paymentMethod,
  }) async {
    try {
      await _firestore.collection('draft_transaksi').doc('active_draft').set({
        'code': code,
        'customerName': customerName,
        'vehicleInfo': vehicleInfo,
        'customerPhone': customerPhone,
        'items': items.map((i) => i.toMap()).toList(),
        'paymentMethod': paymentMethod,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Firestore saveDraft failed: $e');
    }
  }

  /// Ambil draft transaksi yang tersimpan
  Future<Map<String, dynamic>?> getDraft() async {
    try {
      final doc = await _firestore.collection('draft_transaksi').doc('active_draft').get();
      if (doc.exists && doc.data() != null) {
        return doc.data();
      }
    } catch (e) {
      debugPrint('Firestore getDraft failed: $e');
    }
    return null;
  }

  /// Hapus draft transaksi setelah selesai checkout atau dibatalkan
  Future<void> clearDraft() async {
    try {
      await _firestore.collection('draft_transaksi').doc('active_draft').delete();
    } catch (e) {
      debugPrint('Firestore clearDraft failed: $e');
    }
  }

  /// Hapus transaksi penjualan (mis. draft Belum Selesai yang dibatalkan)
  Future<void> deleteTransaksi(TransaksiPenjualanModel trx) async {
    final list = List<TransaksiPenjualanModel>.from(transactionsNotifier.value);
    list.removeWhere((t) => t.code == trx.code || (t.id.isNotEmpty && t.id == trx.id));
    transactionsNotifier.value = list;

    try {
      await _firestore.collection('transaksi_penjualan').doc(trx.code).delete();
    } catch (e) {
      debugPrint('Firestore deleteTransaksi failed (local removed): $e');
    }
  }

  /// Total omzet penjualan hari ini
  int getTodayOmzet() {
    final now = DateTime.now();
    return transactions
        .where((t) =>
            t.dateTime.year == now.year &&
            t.dateTime.month == now.month &&
            t.dateTime.day == now.day)
        .fold(0, (total, t) => total + t.totalBayar);
  }
}
