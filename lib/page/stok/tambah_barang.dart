import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../components/back_button_circle.dart';
import '../../components/rupiah_formatter.dart';
import '../../services/barang_service.dart';
import '../../services/pembelian_service.dart';

class TambahBarangPage extends StatefulWidget {
  final Map<String, dynamic>? userData;

  const TambahBarangPage({super.key, this.userData});

  @override
  State<TambahBarangPage> createState() => _TambahBarangPageState();
}

class _TambahBarangPageState extends State<TambahBarangPage> {
  // Warna Design System Penpot MotoManage
  Color get bgDark => AdaptiveColor.resolve(context, Color(0xFF0E1015));
  Color get cardBg => AdaptiveColor.resolve(context, Color(0xFF151821));
  Color get cardBorder => AdaptiveColor.resolve(context, Color(0xFF222634));
  Color get accentRed => AdaptiveColor.resolve(context, Color(0xFFFF1E27));
  Color get accentGreen => AdaptiveColor.resolve(context, Color(0xFF22C55E));
  Color get accentBlue => AdaptiveColor.resolve(context, Color(0xFF38BDF8));
  Color get textWhite => AdaptiveColor.resolve(context, Color(0xFFFFFFFF));
  Color get textMuted => AdaptiveColor.resolve(context, Color(0xFF94A3B8));
  Color get textDim => AdaptiveColor.resolve(context, Color(0xFF6B7280));

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _categoryController = TextEditingController();
  final TextEditingController _buyPriceController = TextEditingController();
  final TextEditingController _sellPriceController = TextEditingController();
  final TextEditingController _stockController = TextEditingController(text: '1');
  final TextEditingController _supplierController = TextEditingController(text: 'Toko Sumber Jaya');

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _buyPriceController.dispose();
    _sellPriceController.dispose();
    _stockController.dispose();
    _supplierController.dispose();
    super.dispose();
  }

  void _handleSave() async {
    if (_isLoading) return;
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      final name = _nameController.text.trim();
      final category = _categoryController.text.trim();
      final buyPrice = int.tryParse(
            _buyPriceController.text.replaceAll(RegExp(r'[^0-9]'), ''),
          ) ??
          0;
      final sellPrice = int.tryParse(
            _sellPriceController.text.replaceAll(RegExp(r'[^0-9]'), ''),
          ) ??
          0;
      final stockQty = int.tryParse(
            _stockController.text.replaceAll(RegExp(r'[^0-9]'), ''),
          ) ??
          1;
      final supplierName = _supplierController.text.trim().isNotEmpty
          ? _supplierController.text.trim()
          : 'Toko Sumber Jaya';

      final now = DateTime.now();
      final dateStr =
          'Diedit ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} ${now.day}/${now.month}/${now.year}';

      final newBarang = BarangModel(
        id: 'brg-${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        category: category,
        buyPrice: buyPrice,
        sellPrice: sellPrice,
        stock: stockQty,
        unit: 'Pcs',
        lastUpdated: dateStr,
      );

      // 1. Simpan kategori barang ke Firestore kategori/kategori_barang
      await BarangService().addCategoryHistory(category);

      // 2. Simpan data barang ke Firestore master_barang
      await BarangService().saveBarang(newBarang);

      // 3. JIKA ADA STOK AWAL (> 0) DAN HARGA BELI (> 0), OTOMATIS CATAT PENGELUARAN KE DATABASE!
      if (stockQty > 0 && buyPrice > 0) {
        final totalExpense = buyPrice * stockQty;
        final buyer = (widget.userData?['nama_lengkap'] ??
                widget.userData?['name'] ??
                'Penanggung Jawab')
            .toString();
        final newPembelian = PembelianRecord(
          code: PembelianService().generateBeliCode(),
          dateTime: DateTime.now(),
          buyerName: buyer,
          supplier: supplierName,
          items: [
            RestockItemModel(
              id: newBarang.id,
              name: name,
              category: category,
              buyPrice: buyPrice,
              sellPrice: sellPrice,
              quantity: stockQty,
              unit: 'Pcs',
            ),
          ],
          totalAmount: totalExpense,
          status: 'LUNAS',
          notes: 'Pengadaan awal barang baru: $name ($stockQty Pcs)',
        );

        await PembelianService().savePembelian(newPembelian);
      }

      if (mounted) {
        Navigator.pop(context, newBarang);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgDark,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Header (Tombol Kembali, Judul, Subjudul)
                Row(
                  children: [
                    const BackButtonCircle(),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tambah Barang',
                          style: TextStyle(
                            color: textWhite,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Input data & stok barang baru',
                          style: TextStyle(
                            color: textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // 2. Container Form Card Utama
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: cardBorder, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Field 1: Nama Barang
                      Text(
                        'Nama Barang',
                        style: TextStyle(
                          color: textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _nameController,
                        style: TextStyle(color: textWhite, fontSize: 13),
                        validator: (val) => val == null || val.trim().isEmpty
                            ? 'Nama barang wajib diisi'
                            : null,
                        decoration: _buildInputDecoration('Nama barang'),
                      ),
                      const SizedBox(height: 18),

                      // Field 2: Kategori (Satu Textbox terpadu dengan Dropdown Kategori Firestore)
                      Text(
                        'Kategori Barang',
                        style: TextStyle(
                          color: textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ValueListenableBuilder<List<String>>(
                        valueListenable: BarangService().categoriesNotifier,
                        builder: (context, categories, _) {
                          return TextFormField(
                            controller: _categoryController,
                            style: TextStyle(
                              color: textWhite,
                              fontSize: 13,
                            ),
                            validator: (val) =>
                                val == null || val.trim().isEmpty
                                    ? 'Kategori barang wajib diisi'
                                    : null,
                            decoration: InputDecoration(
                              hintText: 'Ketik atau pilih kategori...',
                              hintStyle: TextStyle(
                                color: textDim,
                                fontSize: 12,
                              ),
                              filled: true,
                              fillColor: bgDark,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: cardBorder),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: cardBorder),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: accentRed),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              suffixIcon: categories.isEmpty
                                  ? null
                                  : PopupMenuButton<String>(
                                      icon: Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        color: textMuted,
                                        size: 22,
                                      ),
                                      color: cardBg,
                                      elevation: 8,
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12),
                                        side: BorderSide(
                                          color: cardBorder,
                                          width: 1.2,
                                        ),
                                      ),
                                      tooltip: 'Pilih kategori',
                                      onSelected: (cat) {
                                        setState(() {
                                          _categoryController.text = cat;
                                        });
                                      },
                                      itemBuilder: (context) {
                                        return [
                                          PopupMenuItem<String>(
                                            enabled: false,
                                            height: 28,
                                            child: Text(
                                              'DAFTAR KATEGORI',
                                              style: TextStyle(
                                                color: textDim,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ),
                                          const PopupMenuDivider(height: 1),
                                          ...categories.map(
                                            (cat) => PopupMenuItem<String>(
                                              value: cat,
                                              height: 38,
                                              child: Row(
                                                children: [
                                                  Icon(
                                                    Icons.category_rounded,
                                                    color: textDim,
                                                    size: 16,
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    cat,
                                                    style: TextStyle(
                                                      color: textWhite,
                                                      fontSize: 12.5,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ];
                                      },
                                    ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 18),

                      // Field 3: Harga Beli
                      Text(
                        'Harga Beli',
                        style: TextStyle(
                          color: textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _buyPriceController,
                        keyboardType: TextInputType.number,
                        style: TextStyle(color: textWhite, fontSize: 13),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Harga beli wajib diisi';
                          }
                          final parsed = int.tryParse(
                            val.replaceAll(RegExp(r'[^0-9]'), ''),
                          );
                          if (parsed == null || parsed <= 0) {
                            return 'Harga beli harus lebih dari 0';
                          }
                          return null;
                        },
                        onChanged: (val) {
                          final clean = val.replaceAll(RegExp(r'[^0-9]'), '');
                          if (clean.isNotEmpty) {
                            final formatted = formatRibuan(int.parse(clean));
                            if (formatted != val) {
                              _buyPriceController.value = TextEditingValue(
                                text: formatted,
                                selection: TextSelection.collapsed(
                                  offset: formatted.length,
                                ),
                              );
                            }
                          }
                        },
                        decoration: _buildInputDecoration(
                          '0',
                          prefixText: 'Rp ',
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Field 4: Harga Jual
                      Text(
                        'Harga Jual',
                        style: TextStyle(
                          color: textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _sellPriceController,
                        keyboardType: TextInputType.number,
                        style: TextStyle(color: textWhite, fontSize: 13),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Harga jual wajib diisi';
                          }
                          final parsed = int.tryParse(
                            val.replaceAll(RegExp(r'[^0-9]'), ''),
                          );
                          if (parsed == null || parsed <= 0) {
                            return 'Harga jual harus lebih dari 0';
                          }
                          return null;
                        },
                        onChanged: (val) {
                          final clean = val.replaceAll(RegExp(r'[^0-9]'), '');
                          if (clean.isNotEmpty) {
                            final formatted = formatRibuan(int.parse(clean));
                            if (formatted != val) {
                              _sellPriceController.value = TextEditingValue(
                                text: formatted,
                                selection: TextSelection.collapsed(
                                  offset: formatted.length,
                                ),
                              );
                            }
                          }
                        },
                        decoration: _buildInputDecoration(
                          '0',
                          prefixText: 'Rp ',
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Field 5: Jumlah Stok Awal / Pembelian
                      Row(
                        children: [
                          Expanded(
                            flex: 5,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Jumlah Stok Beli',
                                  style: TextStyle(
                                    color: textMuted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _stockController,
                                  keyboardType: TextInputType.number,
                                  style: TextStyle(color: textWhite, fontSize: 13),
                                  validator: (val) {
                                    if (val == null || val.trim().isEmpty) {
                                      return 'Stok wajib diisi';
                                    }
                                    final parsed = int.tryParse(val.replaceAll(RegExp(r'[^0-9]'), ''));
                                    if (parsed == null || parsed < 0) {
                                      return 'Stok tidak valid';
                                    }
                                    return null;
                                  },
                                  onChanged: (_) => setState(() {}),
                                  decoration: _buildInputDecoration('1', suffixText: 'Pcs'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 6,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Toko / Pemasok (Supplier)',
                                  style: TextStyle(
                                    color: textMuted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _supplierController,
                                  style: TextStyle(color: textWhite, fontSize: 13),
                                  decoration: _buildInputDecoration('Toko Sumber Jaya'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Box Rekap Biaya Pengeluaran Pembelian Stok Baru
                      Builder(
                        builder: (context) {
                          final buyPrice = int.tryParse(
                                _buyPriceController.text.replaceAll(RegExp(r'[^0-9]'), ''),
                              ) ??
                              0;
                          final stockQty = int.tryParse(
                                _stockController.text.replaceAll(RegExp(r'[^0-9]'), ''),
                              ) ??
                              1;
                          final totalBiaya = buyPrice * stockQty;

                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: totalBiaya > 0 ? AdaptiveColor.resolve(context, Color(0xFF1E1418)) : AdaptiveColor.resolve(context, Color(0xFF12151D)),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: totalBiaya > 0 ? AdaptiveColor.resolve(context, Color(0xFF5A1E27)) : cardBorder,
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  totalBiaya > 0 ? Icons.shopping_bag_rounded : Icons.info_outline_rounded,
                                  color: totalBiaya > 0 ? AdaptiveColor.resolve(context, Color(0xFFF87171)) : textDim,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        totalBiaya > 0
                                            ? 'Pengeluaran Beli: ${formatRupiah(totalBiaya)}'
                                            : 'Total Pengeluaran: Rp 0',
                                        style: TextStyle(
                                          color: totalBiaya > 0 ? AdaptiveColor.resolve(context, Color(0xFFF87171)) : textWhite,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        totalBiaya > 0
                                            ? 'Otomatis masuk ke Box Pengeluaran & mengurangi laba di Laporan Keuangan.'
                                            : 'Masukkan harga beli & jumlah stok untuk mencatat uang pengeluaran.',
                                        style: TextStyle(
                                          color: totalBiaya > 0 ? textMuted : textDim,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // 3. Tombol Simpan Barang
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentRed,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: _isLoading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Simpan Barang',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration(String hint, {String? prefixText, String? suffixText}) {
    return InputDecoration(
      hintText: hint,
      prefixText: prefixText,
      prefixStyle: TextStyle(
        color: textWhite,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      suffixText: suffixText,
      suffixStyle: TextStyle(
        color: textMuted,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: TextStyle(color: textDim, fontSize: 12),
      filled: true,
      fillColor: bgDark,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: cardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: accentRed),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: accentRed),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: accentRed),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }
}

// Backward compatibility alias
typedef TambahSparepartPage = TambahBarangPage;
