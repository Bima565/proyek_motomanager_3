import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../components/back_button_circle.dart';
import '../../components/rupiah_formatter.dart';
import '../../services/qris_service.dart';
import '../../services/transaksi_service.dart';
import 'nota_pembayaran.dart';

import '../../components/popup_notifkasi.dart';
/// Halaman Pembayaran QRIS MotoManage
/// Menampilkan QR code pembayaran yang diatur Superadmin di Cloud Firestore
/// dengan verifikasi/konfirmasi sebelum lanjut ke Nota Pembayaran.
class HalamanQrisPage extends StatefulWidget {
  final TransaksiPenjualanModel transaksi;
  final Map<String, dynamic>? userData;

  const HalamanQrisPage({
    super.key,
    required this.transaksi,
    this.userData,
  });

  @override
  State<HalamanQrisPage> createState() => _HalamanQrisPageState();
}

class _HalamanQrisPageState extends State<HalamanQrisPage> {
  // Palet Warna Penpot MotoManage
  Color get bgDark => AdaptiveColor.resolve(context, Color(0xFF0E1015));
  Color get cardBg => AdaptiveColor.resolve(context, Color(0xFF151821));
  Color get cardBorder => AdaptiveColor.resolve(context, Color(0xFF222634));
  Color get accentRed => AdaptiveColor.resolve(context, Color(0xFFFF1E27));
  Color get accentGreen => AdaptiveColor.resolve(context, Color(0xFF22C55E));
  Color get accentBlue => AdaptiveColor.resolve(context, Color(0xFF38BDF8));
  Color get textWhite => AdaptiveColor.resolve(context, Color(0xFFFFFFFF));
  Color get textMuted => AdaptiveColor.resolve(context, Color(0xFF94A3B8));
  Color get textDim => AdaptiveColor.resolve(context, Color(0xFF64748B));

  bool _isProcessing = false;

  /// Menampilkan dialog konfirmasi pembayaran sebelum menyimpan transaksi & membuka nota
  void _showConfirmationDialog() {
    showDialog(
      context: context,
      barrierDismissible: !_isProcessing,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: cardBorder),
          ),
          title: Row(
            children: [
              Icon(Icons.verified_user_rounded, color: accentGreen, size: 24),
              SizedBox(width: 10),
              Text(
                'Konfirmasi QRIS',
                style: TextStyle(
                  color: textWhite,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pastikan dana pembayaran telah berhasil masuk ke mutasi/notifikasi bengkel:',
                style: TextStyle(color: AdaptiveColor.resolve(context, Colors.white), fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: bgDark,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL PEMBAYARAN',
                      style: TextStyle(
                        color: AdaptiveColor.resolve(context, Colors.white70),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatRupiah(widget.transaksi.totalBayar),
                      style: TextStyle(
                        color: accentGreen,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Pelanggan: ${widget.transaksi.customerName}',
                      style: TextStyle(color: AdaptiveColor.resolve(context, Colors.white), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: _isProcessing ? null : () => Navigator.pop(dialogCtx),
              child: Text('Batal', style: TextStyle(color: AdaptiveColor.resolve(context, Colors.white70))),
            ),
            ElevatedButton(
              onPressed: _isProcessing
                  ? null
                  : () {
                      Navigator.pop(dialogCtx);
                      _confirmAndCompleteTransaction();
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: accentGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Ya, Pembayaran Lunas',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Eksekusi simpan transaksi & alihkan ke Nota Pembayaran
  Future<void> _confirmAndCompleteTransaction() async {
    setState(() => _isProcessing = true);

    try {
      // 1. Simpan transaksi ke Firestore & local state via TransaksiService
      await TransaksiService().saveTransaksi(widget.transaksi);

      if (!mounted) return;

      PopupNotifikasi.success(context, 'Pembayaran QRIS ${widget.transaksi.code} berhasil diverifikasi!');

      // 2. Langsung menuju halaman Nota Pembayaran
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => NotaPembayaranPage(
            transaksi: widget.transaksi,
            userData: widget.userData,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      PopupNotifikasi.error(context, 'Gagal memproses transaksi: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgDark,
      body: SafeArea(
        child: Column(
          children: [
            // 1. Header Halaman
            _buildHeader(),

            // 2. Konten Utama (Scrollable)
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Card Ringkasan Tagihan
                    _buildSummaryCard(),
                    const SizedBox(height: 16),

                    // Card QRIS Display
                    _buildQrisCard(),
                    const SizedBox(height: 16),

                    // Panduan Pelanggan
                    _buildInstructionCard(),
                  ],
                ),
              ),
            ),

            // 3. Tombol Lanjut / Konfirmasi di Bagian Bawah
            _buildBottomAction(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: bgDark,
        border: Border(bottom: BorderSide(color: cardBorder, width: 1)),
      ),
      child: Row(
        children: [
          const BackButtonCircle(),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pembayaran QRIS',
                  style: TextStyle(
                    color: textWhite,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  widget.transaksi.code,
                  style: TextStyle(
                    color: accentBlue,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AdaptiveColor.resolve(context, Color(0xFF1E293B)),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AdaptiveColor.resolve(context, Color(0xFF334155))),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.qr_code_2_rounded, color: accentBlue, size: 16),
                SizedBox(width: 5),
                Text(
                  'QRIS',
                  style: TextStyle(
                    color: textWhite,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        children: [
          Text(
            'TOTAL YANG HARUS DIBAYAR',
            style: TextStyle(
              color: textDim,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            formatRupiah(widget.transaksi.totalBayar),
            style: TextStyle(
              color: textWhite,
              fontSize: 26,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 12),
          Divider(color: cardBorder, height: 1),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildMetaItem('Pelanggan', widget.transaksi.customerName),
              _buildMetaItem('Kendaraan', widget.transaksi.vehicleInfo.isNotEmpty ? widget.transaksi.vehicleInfo : '-'),
              _buildMetaItem('Kasir', widget.transaksi.kasirName),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetaItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: TextStyle(color: textDim, fontSize: 10),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: textWhite,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildQrisCard() {
    return ValueListenableBuilder<String?>(
      valueListenable: QrisService().qrisBase64Notifier,
      builder: (context, qrisBase64, _) {
        final Uint8List? qrisBytes = QrisService.decodeBase64(qrisBase64);

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cardBorder),
          ),
          child: Column(
            children: [
              if (qrisBytes != null)
                // Frame Putih untuk Kontras Scan QRIS yang Optimal (dari Firebase Firestore)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AdaptiveColor.resolve(context, Colors.white),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      qrisBytes,
                      width: double.infinity,
                      fit: BoxFit.fitWidth,
                      errorBuilder: (context, error, stackTrace) {
                        return _buildQrisNotSetupBox();
                      },
                    ),
                  ),
                )
              else
                _buildQrisNotSetupBox(),
              const SizedBox(height: 14),
              Text(
                'MotoManage Workshop Digital Pay',
                style: TextStyle(
                  color: textWhite,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                qrisBytes != null
                    ? 'Mendukung GoPay, OVO, DANA, BCA, Mandiri, BRI, & Semua Bank/e-Wallet'
                    : 'Pembayaran QRIS belum di-setup oleh Superadmin',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: qrisBytes != null ? textDim : accentRed,
                  fontSize: 10,
                  fontWeight: qrisBytes != null ? FontWeight.normal : FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQrisNotSetupBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 20),
      decoration: BoxDecoration(
        color: bgDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentRed.withValues(alpha: 0.5)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.qr_code_2_rounded,
            color: accentRed.withValues(alpha: 0.85),
            size: 56,
          ),
          const SizedBox(height: 12),
          Text(
            'Pembayaran QRIS Belum Di-setup',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: textWhite,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Superadmin belum mengunggah gambar QR Code QRIS di Firebase. Silakan hubungi Superadmin untuk mengatur QRIS melalui menu Profil.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: textMuted,
              fontSize: 11.5,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AdaptiveColor.resolve(context, Color(0xFF0F172A)),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdaptiveColor.resolve(context, Color(0xFF1E293B))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: accentBlue, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Instruksi Pembayaran Pelanggan:',
                  style: TextStyle(
                    color: textWhite,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '1. Buka aplikasi e-Wallet atau m-Banking.\n2. Arahkan scanner ke kode QR di atas.\n3. Masukkan / cek nominal sesuai total bayar.\n4. Kasir klik tombol di bawah setelah dana masuk.',
                  style: TextStyle(
                    color: textMuted,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomAction() {
    return ValueListenableBuilder<String?>(
      valueListenable: QrisService().qrisBase64Notifier,
      builder: (context, qrisBase64, _) {
        final bool hasQris = QrisService.decodeBase64(qrisBase64) != null;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: bgDark,
            border: Border(top: BorderSide(color: cardBorder, width: 1)),
          ),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: (_isProcessing || !hasQris) ? null : _showConfirmationDialog,
              style: ElevatedButton.styleFrom(
                backgroundColor: accentRed,
                disabledBackgroundColor: cardBorder,
                foregroundColor: Colors.white,
                disabledForegroundColor: textDim,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              child: _isProcessing
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          hasQris
                              ? Icons.check_circle_outline_rounded
                              : Icons.warning_amber_rounded,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          hasQris
                              ? 'Konfirmasi Pembayaran Selesai'
                              : 'QRIS Belum Di-setup Superadmin',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}
