import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../components/moto_bottom_nav.dart';
import 'stok/data_barang.dart';
import 'stok/master_jasa.dart';
import 'stok/tambah_jasa.dart';
import 'stok/tambah_barang.dart';

/// Screen 11 - (FR05, FR06) Navigasi Tambah Data Stok & Jasa
class KelolaStokJasaPage extends StatefulWidget {
  final Map<String, dynamic>? userData;
  final bool showBottomNav;

  const KelolaStokJasaPage({
    super.key,
    this.userData,
    this.showBottomNav = true,
  });

  @override
  State<KelolaStokJasaPage> createState() => _KelolaStokJasaPageState();
}

class _KelolaStokJasaPageState extends State<KelolaStokJasaPage> {
  // Warna Design System Penpot MotoManage
  Color get bgDark => AdaptiveColor.resolve(context, Color(0xFF0E1015));
  Color get cardBg => AdaptiveColor.resolve(context, Color(0xFF151821));
  Color get accentRed => AdaptiveColor.resolve(context, Color(0xFFFF1E27));
  Color get accentBlue => AdaptiveColor.resolve(context, Color(0xFF38BDF8));
  Color get textWhite => AdaptiveColor.resolve(context, Color(0xFFFFFFFF));
  Color get textMuted => AdaptiveColor.resolve(context, Color(0xFF94A3B8));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgDark,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header Judul
              Text(
                'Tambah Data Stok & Jasa',
                style: TextStyle(
                  color: textWhite,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 20),

              // 2. Card 1: Tambah Barang & Stok (FR05)
              _buildCategoryCard(
                title: 'Tambah Barang & Stok',
                description:
                    'Input stok baru suku cadang, oli, ban, busi, aki, kampas rem, serta atur harga modal & jual.',
                icon: Icons.all_inbox_rounded,
                iconColor: accentBlue,
                iconBg: AdaptiveColor.resolve(context, Color(0xFF101B2B)),
                borderColor: AdaptiveColor.resolve(context, Color(0xFF1E3A5F)),
                buttonLabel: 'Buka Data Barang ›',
                buttonBg: AdaptiveColor.resolve(context, Color(0xFF0F1E33)),
                buttonTextColor: AdaptiveColor.resolve(context, Color(0xFF60A5FA)),
                onCardTap: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => TambahBarangPage(userData: widget.userData),
                    ),
                  );
                  if (result != null && mounted) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: AdaptiveColor.snackBar(context, Color(0xFF143322)),
                        content: Row(
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              color: AdaptiveColor.resolve(context, Color(0xFF22C55E)),
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Barang "${result.name}" berhasil ditambahkan ke database!',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                },
                onButtonTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          DataBarangPage(userData: widget.userData),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),

              // 4. Card 2: Tambah Layanan Jasa (FR06)
              _buildCategoryCard(
                title: 'Tambah Layanan Jasa',
                description:
                    'Input jenis pengerjaan servis baru, tune-up, servis CVT, overhaul mesin, tambal ban, dan tarif jasa.',
                icon: Icons.construction_rounded,
                iconColor: accentRed,
                iconBg: AdaptiveColor.resolve(context, Color(0xFF281116)),
                borderColor: AdaptiveColor.resolve(context, Color(0xFF4A1A22)),
                buttonLabel: 'Buka Master Jasa ›',
                buttonBg: AdaptiveColor.resolve(context, Color(0xFF281116)),
                buttonTextColor: AdaptiveColor.resolve(context, Color(0xFFF87171)),
                onCardTap: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const TambahJasaPage(),
                    ),
                  );
                  if (result != null && mounted) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: AdaptiveColor.snackBar(context, Color(0xFF143322)),
                        content: Row(
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              color: AdaptiveColor.resolve(context, Color(0xFF22C55E)),
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Layanan "${result.name}" berhasil ditambahkan ke database!',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                },
                onButtonTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          MasterJasaPage(userData: widget.userData),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: (widget.showBottomNav == true)
          ? MotoBottomNav(
              currentIndex: 2,
              userData: widget.userData,
            )
          : null,
    );
  }

  Widget _buildCategoryCard({
    required String title,
    required String description,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required Color borderColor,
    required String buttonLabel,
    required Color buttonBg,
    required Color buttonTextColor,
    required VoidCallback onCardTap,
    required VoidCallback onButtonTap,
  }) {
    final bool isLight = Theme.of(context).brightness == Brightness.light;

    // Mode cerah: kartu putih dengan border & ikon solid penuh (gaya referensi).
    final Color effectiveBorder = isLight ? iconColor : borderColor;
    final Color effectiveIconBg = isLight ? iconColor : iconBg;
    final Color effectiveIconColor = isLight ? Colors.white : iconColor;
    final Color effectiveButtonBg = isLight ? iconColor : buttonBg;
    final Color effectiveButtonText = isLight ? Colors.white : buttonTextColor;

    return GestureDetector(
      onTap: onCardTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: effectiveBorder,
            width: isLight ? 2 : 1.2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon Box
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: effectiveIconBg,
                    borderRadius: BorderRadius.circular(12),
                    border: isLight
                        ? null
                        : Border.all(
                            color: AdaptiveColor.alpha(context, iconColor, 0.6),
                            width: 1,
                          ),
                  ),
                  child: Center(
                    child: Icon(icon, color: effectiveIconColor, size: 24),
                  ),
                ),
                const SizedBox(width: 14),

                // Teks Judul & Deskripsi
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: textWhite,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        description,
                        style: TextStyle(
                          color: textMuted,
                          fontSize: 11.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),

                // Chevron Arrow
                Icon(
                  Icons.chevron_right_rounded,
                  color: iconColor,
                  size: 22,
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Tombol Pill Navigasi
            GestureDetector(
              onTap: onButtonTap,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: effectiveButtonBg,
                  borderRadius: BorderRadius.circular(20),
                  border: isLight
                      ? null
                      : Border.all(color: borderColor, width: 1),
                ),
                child: Text(
                  buttonLabel,
                  style: TextStyle(
                    color: effectiveButtonText,
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
