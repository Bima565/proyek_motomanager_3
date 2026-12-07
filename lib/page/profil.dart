import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/app_theme.dart';
import 'package:url_launcher/url_launcher.dart';
import '../components/create_password_dialog.dart';
import '../components/moto_bottom_nav.dart';
import '../components/profile_avatar.dart';
import '../components/profile_image_crop_page.dart';
import '../components/status_badge.dart';
import '../hooks/firebase_auth.dart';
import '../services/profile_image_service.dart';
import '../services/qris_service.dart';
import 'profil/dasboard.dart';
import 'login.dart';

import '../components/popup_notifkasi.dart';
class ProfilPage extends StatefulWidget {
  final Map<String, dynamic>? userData;
  final Function(int)? onNavigateTab;
  final bool showBottomNav;

  const ProfilPage({
    super.key,
    this.userData,
    this.onNavigateTab,
    this.showBottomNav = true,
  });

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  final AuthService _authService = AuthService();

  // Warna Design System Penpot MotoManage
  Color get bgDark => AdaptiveColor.resolve(context, Color(0xFF0E1015));
  Color get cardBg => AdaptiveColor.resolve(context, Color(0xFF151821));
  Color get cardBorder => AdaptiveColor.resolve(context, Color(0xFF222634));
  Color get accentRed => AdaptiveColor.resolve(context, Color(0xFFFF2A35));
  Color get accentBlue => AdaptiveColor.resolve(context, Color(0xFF38BDF8));
  Color get accentGreen => AdaptiveColor.resolve(context, Color(0xFF22C55E));
  Color get textWhite => AdaptiveColor.resolve(context, Color(0xFFFFFFFF));
  Color get textMuted => AdaptiveColor.resolve(context, Color(0xFF9CA3AF));
  Color get textDim => AdaptiveColor.resolve(context, Color(0xFF6B7280));

  static const String privacyPolicyUrl =
      'https://motomanagekel3.web.app/privacy-policy.html';

  String? _customUsername;
  String? _customPhotoBase64;
  bool _isUploadingPhoto = false;
  Map<String, dynamic>? _liveUserData;

  @override
  void initState() {
    super.initState();
    _loadLiveUserData();
  }

  void _loadLiveUserData() async {
    final profile = await _authService.getCurrentUserProfile();
    if (profile != null && mounted) {
      setState(() {
        _liveUserData = profile;
      });
    } else {
      final email =
          widget.userData?['email'] ?? _authService.currentUser?.email;
      if (email != null && email.isNotEmpty) {
        final profileEmail = await _authService.getUserProfileByEmail(email);
        if (profileEmail != null && mounted) {
          setState(() {
            _liveUserData = profileEmail;
          });
        }
      }
    }
  }

  bool get _isSuperAdmin {
    final role = (_liveUserData?['role'] ?? widget.userData?['role'] ?? '')
        .toString()
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[\s_-]'), '');
    return role == 'superadmin';
  }

  String _getUserInitials(String name) {
    if (name.trim().isEmpty) return 'U';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
  }

  Future<void> _handleChangePhoto() async {
    if (_isUploadingPhoto) return;

    Uint8List? pickedBytes;
    try {
      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 100,
      );
      if (picked == null) return;
      pickedBytes = await picked.readAsBytes();
    } catch (e) {
      if (mounted) {
        PopupNotifikasi.error(context, 'Gagal mengambil gambar: $e');
      }
      return;
    }

    if (!mounted || pickedBytes.isEmpty) return;

    final Uint8List? cropped =
        await ProfileImageCropPage.show(context, pickedBytes);
    if (!mounted || cropped == null) return;

    setState(() => _isUploadingPhoto = true);
    try {
      // Wajib dikompres sebelum masuk Firestore.
      final Uint8List compressed = await ProfileImageService.compress(cropped);
      await _authService.updateUserPhoto(compressed);
      if (!mounted) return;
      setState(() {
        _customPhotoBase64 = ProfileImageService.toBase64(compressed);
        _isUploadingPhoto = false;
      });
      PopupNotifikasi.success(context, 'Foto profil berhasil diperbarui.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUploadingPhoto = false);
      PopupNotifikasi.error(context, 'Gagal menyimpan foto profil: $e');
    }
  }

  void _handleChangePassword(String email) async {
    final result = await CreatePasswordDialog.show(
      context,
      email: email,
      isChangePassword: true,
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AdaptiveColor.snackBar(context, Color(0xFF143322)),
          content: Text('Kata sandi akun Anda berhasil diperbarui!'),
        ),
      );
    }
  }

  void _showChangeEmailDialog(String currentEmail) {
    final emailController = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: cardBorder),
          ),
          title: Text('Ganti Email Akun',
              style: TextStyle(color: textWhite, fontSize: 16, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Email Saat Ini', style: TextStyle(color: AdaptiveColor.resolve(context, Colors.white), fontSize: 12)),
              const SizedBox(height: 4),
              Text(
                currentEmail,
                style: TextStyle(color: AdaptiveColor.resolve(context, Colors.white70), fontSize: 13),
              ),
              const SizedBox(height: 14),
              Text('Email Baru', style: TextStyle(color: AdaptiveColor.resolve(context, Colors.white), fontSize: 12)),
              const SizedBox(height: 6),
              TextField(
                controller: emailController,
                style: TextStyle(color: textWhite),
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  hintText: 'user@motomanage.id',
                  hintStyle: TextStyle(color: textDim),
                  filled: true,
                  fillColor: bgDark,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: cardBorder),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isLoading ? null : () => Navigator.pop(ctx),
              child: Text('Batal', style: TextStyle(color: AdaptiveColor.resolve(context, Colors.white70))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: accentRed,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: isLoading
                  ? null
                  : () async {
                      final newEmail = emailController.text.trim();
                      if (newEmail.isEmpty || !newEmail.contains('@')) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AdaptiveColor.snackBar(context, Color(0xFF3B1517)),
                            content: Text('Masukkan alamat email yang valid!'),
                          ),
                        );
                        return;
                      }

                      if (newEmail.toLowerCase() == currentEmail.toLowerCase()) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AdaptiveColor.snackBar(context, Color(0xFF3B1517)),
                            content: Text('Email baru sama dengan email saat ini!'),
                          ),
                        );
                        return;
                      }

                      setDialogState(() => isLoading = true);
                      try {
                        await _authService.updateUserEmail(newEmail);

                        if (mounted) {
                          setState(() {
                            if (_liveUserData != null) {
                              _liveUserData!['email'] = newEmail;
                            }
                            if (widget.userData != null) {
                              widget.userData!['email'] = newEmail;
                            }
                          });
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: AdaptiveColor.snackBar(context, Color(0xFF143322)),
                              content: Text('Email berhasil diperbarui'),
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isLoading = false);
                        if (mounted) {
                          PopupNotifikasi.error(context, 'Gagal memperbarui email: $e');
                        }
                      }
                    },
              child: isLoading
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text('Simpan', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditProfileDialog(
      String currentName, String currentEmail, String currentPhone) {
    final nameController = TextEditingController(text: currentName);
    final phoneController = TextEditingController(text: currentPhone);
    bool isLoading = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: cardBorder),
          ),
          title: Text('Ubah Data Diri',
              style: TextStyle(color: textWhite, fontSize: 16, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Nama Lengkap', style: TextStyle(color: AdaptiveColor.resolve(context, Colors.white), fontSize: 12)),
              const SizedBox(height: 6),
              TextField(
                controller: nameController,
                style: TextStyle(color: textWhite),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: bgDark,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: cardBorder),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 12),
              Text('Nomor Telepon', style: TextStyle(color: AdaptiveColor.resolve(context, Colors.white), fontSize: 12)),
              const SizedBox(height: 6),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                style: TextStyle(color: textWhite),
                decoration: InputDecoration(
                  hintText: 'Contoh: 081234567890',
                  hintStyle: TextStyle(color: textDim),
                  filled: true,
                  fillColor: bgDark,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: cardBorder),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 12),
              Text('Email', style: TextStyle(color: AdaptiveColor.resolve(context, Colors.white), fontSize: 12)),
              const SizedBox(height: 4),
              Text(
                currentEmail,
                style: TextStyle(color: AdaptiveColor.resolve(context, Colors.white70), fontSize: 13),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isLoading ? null : () => Navigator.pop(ctx),
              child: Text('Batal', style: TextStyle(color: AdaptiveColor.resolve(context, Colors.white70))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: accentRed,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: isLoading
                  ? null
                  : () async {
                      final newName = nameController.text.trim();
                      final newPhone = phoneController.text.trim();
                      if (newName.isEmpty) return;

                      setDialogState(() => isLoading = true);
                      try {
                        // Simpan perubahan ke Firestore & Firebase Auth
                        await _authService.updateUserProfile(
                          namaLengkap: newName,
                          noTelepon: newPhone,
                        );

                        if (mounted) {
                          setState(() {
                            _customUsername = newName;
                            if (_liveUserData != null) {
                              _liveUserData!['nama_lengkap'] = newName;
                              _liveUserData!['no_telepon'] = newPhone;
                            }
                            if (widget.userData != null) {
                              widget.userData!['nama_lengkap'] = newName;
                              widget.userData!['no_telepon'] = newPhone;
                            }
                          });
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: AdaptiveColor.snackBar(context, Color(0xFF143322)),
                              content: Text('Data profil berhasil disimpan'),
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isLoading = false);
                        if (mounted) {
                          PopupNotifikasi.error(context, 'Gagal menyimpan profil: $e');
                        }
                      }
                    },
              child: isLoading
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text('Simpan', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _handleLogout(String email) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: cardBorder),
        ),
        title: Text('Konfirmasi Keluar',
            style: TextStyle(color: textWhite, fontWeight: FontWeight.bold, fontSize: 16)),
        content: Text(
          'Apakah Anda yakin ingin keluar dari akun MotoManage?',
          style: TextStyle(color: AdaptiveColor.resolve(context, Colors.white), fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal', style: TextStyle(color: AdaptiveColor.resolve(context, Colors.white70))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: accentRed,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await _authService.signOut();
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (context) => LoginPage(initialEmail: email),
                  ),
                  (route) => false,
                );
              }
            },
            child: Text('Keluar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _openPrivacyPolicy() async {
    final uri = Uri.parse(privacyPolicyUrl);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) throw Exception('Tidak dapat membuka tautan');
    } catch (e) {
      if (!mounted) return;
      PopupNotifikasi.error(context, 'Gagal membuka Kebijakan Privasi: $e');
    }
  }

  void _handleDeleteAccount(String email) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: cardBorder),
        ),
        title: Text('Hapus Akun Permanen',
            style: TextStyle(
                color: textWhite, fontWeight: FontWeight.bold, fontSize: 16)),
        content: Text(
          'Seluruh data akun dan data bengkel pada database akan dihapus permanen '
          'dan tidak dapat dikembalikan. Lanjutkan?',
          style: TextStyle(color: AdaptiveColor.resolve(context, Colors.white), fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal', style: TextStyle(color: AdaptiveColor.resolve(context, Colors.white70))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: accentRed,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              final navigator = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(context);
              Navigator.pop(ctx);
              try {
                await _authService.deleteCurrentAccount();
                navigator.pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (context) => LoginPage(initialEmail: email),
                  ),
                  (route) => false,
                );
                messenger.showSnackBar(
                  SnackBar(
                    backgroundColor: AdaptiveColor.snackBar(context, Color(0xFF143322)),
                    content: Text('Akun Anda berhasil dihapus permanen.'),
                  ),
                );
              } catch (e) {
                if (!mounted) return;
                PopupNotifikasi.error(context, 'Gagal menghapus akun: $e');
              }
            },
            child: Text('Hapus Akun',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _authService.currentUser;
    final String email = _liveUserData?['email'] ??
        widget.userData?['email'] ??
        currentUser?.email ??
        'sugeng@motomanage.id';
    final String username = _customUsername ??
        _liveUserData?['nama_lengkap'] ??
        widget.userData?['nama_lengkap'] ??
        currentUser?.displayName ??
        'Pengguna';
    final String phone = (_liveUserData?['no_telepon'] ??
            widget.userData?['no_telepon'] ??
            currentUser?.phoneNumber ??
            '')
        .toString();
    final String role = (_liveUserData?['role'] ??
            widget.userData?['role'] ??
            'Kasir')
        .toString()
        .toUpperCase();
    final String initials = _getUserInitials(username);

    return Scaffold(
      backgroundColor: bgDark,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header (Pengaturan & Akun)
              Text(
                'Pengaturan & Akun',
                style: TextStyle(
                  color: textWhite,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Kelola Profil & Pengguna Sistem',
                style: TextStyle(
                  color: textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 18),

              // 2. Card Profil Utama (Inisial, Nama, Email, Role)
              _buildUserProfileCard(initials, username, email, role),
              const SizedBox(height: 24),

              // 2b. Pengaturan Tema Tampilan
              Text(
                'Tema Tampilan',
                style: TextStyle(
                  color: textWhite,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              _buildThemeSelector(),
              const SizedBox(height: 24),

              // 3. Section Pengaturan Akun Mandiri
              Text(
                'Pengaturan Akun Mandiri',
                style: TextStyle(
                  color: textWhite,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              _buildActionMenuItem(
                title: 'Ubah Data Diri & Nomor Telepon',
                onTap: () => _showEditProfileDialog(username, email, phone),
              ),
              const SizedBox(height: 10),
              _buildActionMenuItem(
                title: 'Ganti Email Akun',
                onTap: () => _showChangeEmailDialog(email),
              ),
              const SizedBox(height: 10),
              _buildActionMenuItem(
                title: 'Ganti Kata Sandi (Password)',
                onTap: () => _handleChangePassword(email),
              ),
              const SizedBox(height: 10),
              _buildActionMenuItem(
                title: 'Status Keamanan & Akun (Dashboard)',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          DasboardPage(userData: widget.userData),
                    ),
                  );
                },
              ),
              if (_isSuperAdmin) ...[
                const SizedBox(height: 10),
                _buildQrisMenuItem(username),
              ],
              const SizedBox(height: 24),

              // 4. Card Pencadangan Data Basis Data
              _buildBackupCard(),
              const SizedBox(height: 24),

              // 5. Kebijakan Privasi & Hapus Akun
              _buildActionMenuItem(
                title: 'Kebijakan Privasi',
                onTap: _openPrivacyPolicy,
              ),
              const SizedBox(height: 10),
              _buildActionMenuItem(
                title: 'Hapus Akun Permanen',
                onTap: () => _handleDeleteAccount(email),
              ),
              const SizedBox(height: 24),

              // 6. Tombol Keluar Akun
              _buildLogoutButton(() => _handleLogout(email)),
            ],
          ),
        ),
      ),
      bottomNavigationBar: (widget.showBottomNav == true)
          ? MotoBottomNav(
              currentIndex: _isSuperAdmin ? 5 : 4,
              userData: _liveUserData ?? widget.userData,
            )
          : null,
    );
  }

  // --- WIDGET KOMPONEN ---

  Widget _buildThemeSelector() {
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) {
        final AppThemeMode selected = ThemeController.instance.mode;
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cardBorder, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.palette_outlined, color: accentRed, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'Mode Warna Aplikasi',
                    style: TextStyle(
                      color: textWhite,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Berlaku untuk semua halaman aplikasi',
                style: TextStyle(color: textDim, fontSize: 10.5),
              ),
              const SizedBox(height: 12),
              Row(
                children: AppThemeMode.values.map((mode) {
                  final bool active = mode == selected;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: mode == AppThemeMode.values.last ? 0 : 8,
                      ),
                      child: GestureDetector(
                        onTap: () => ThemeController.instance.setMode(mode),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOut,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: active
                                ? AdaptiveColor.alpha(context, accentRed, 0.14)
                                : bgDark,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: active ? accentRed : cardBorder,
                              width: active ? 1.4 : 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                mode.icon,
                                size: 20,
                                color: active ? accentRed : textDim,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                mode.label,
                                style: TextStyle(
                                  color: active ? accentRed : textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              Text(
                selected.description,
                style: TextStyle(color: textDim, fontSize: 10),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildUserProfileCard(
    String initials,
    String username,
    String email,
    String role,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cardBorder, width: 1),
      ),
      child: Row(
        children: [
          // Foto profil (Google / hasil upload) atau inisial
          ProfileAvatar(
            initials: initials,
            base64Image: _customPhotoBase64 ??
                (_liveUserData?['photo_base64'] ??
                        widget.userData?['photo_base64'])
                    ?.toString(),
            imageUrl: (_liveUserData?['photo_url'] ??
                    widget.userData?['photo_url'])
                ?.toString() ??
                _authService.currentUserPhotoUrl,
            size: 52,
            borderColor: accentRed,
            backgroundColor: AdaptiveColor.surface(context, const Color(0xFF0E1015)),
            textColor: textWhite,
            fontSize: 17,
            onTap: _handleChangePhoto,
            badge: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: accentRed,
                shape: BoxShape.circle,
                border: Border.all(color: bgDark, width: 1.5),
              ),
              child: _isUploadingPhoto
                  ? const Padding(
                      padding: EdgeInsets.all(4),
                      child: CircularProgressIndicator(
                        strokeWidth: 1.6,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.camera_alt_rounded,
                      color: Colors.white,
                      size: 11,
                    ),
            ),
          ),
          const SizedBox(width: 14),

          // Nama & Email
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  username,
                  style: TextStyle(
                    color: textWhite,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  style: TextStyle(
                    color: textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // Badge SUPERADMIN
          StatusBadge(
            label: role,
            tone: StatusBadgeTone.danger,
            fontSize: 9,
            radius: 20,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          ),
        ],
      ),
    );
  }

  Widget _buildActionMenuItem({
    required String title,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: cardBorder, width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: TextStyle(
                color: textWhite,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '›',
              style: TextStyle(
                color: textDim,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQrisMenuItem(String username) {
    return ValueListenableBuilder<String?>(
      valueListenable: QrisService().qrisBase64Notifier,
      builder: (context, qrisBase64, _) {
        final bool hasQris = QrisService.decodeBase64(qrisBase64) != null;
        return InkWell(
          onTap: () => _showQrisSetupSheet(username),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasQris ? cardBorder : accentRed.withValues(alpha: 0.45),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.qr_code_2_rounded,
                  color: hasQris ? accentBlue : accentRed,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'QR Code Pembayaran (QRIS)',
                    style: TextStyle(
                      color: textWhite,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: hasQris
                        ? accentGreen.withValues(alpha: 0.14)
                        : accentRed.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    hasQris ? 'Aktif' : 'Belum Di-setup',
                    style: TextStyle(
                      color: hasQris ? accentGreen : accentRed,
                      fontSize: 9.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '›',
                  style: TextStyle(
                    color: textDim,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showQrisSetupSheet(String username) async {
    bool isSaving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: cardBorder),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return ValueListenableBuilder<String?>(
              valueListenable: QrisService().qrisBase64Notifier,
              builder: (context, qrisBase64, _) {
                final Uint8List? qrisBytes = QrisService.decodeBase64(qrisBase64);
                return Padding(
                  padding: EdgeInsets.only(
                    left: 20,
                    right: 20,
                    top: 16,
                    bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          decoration: BoxDecoration(
                            color: textDim.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Icon(Icons.qr_code_2_rounded, color: accentBlue, size: 22),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Pengaturan QR Code QRIS',
                              style: TextStyle(
                                color: textWhite,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'QR Code disimpan di Firebase Firestore dan langsung tampil di halaman pembayaran QRIS seluruh kasir/admin.',
                        style: TextStyle(color: textMuted, fontSize: 11),
                      ),
                      const SizedBox(height: 16),

                      // Preview QRIS saat ini
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: qrisBytes != null ? Colors.white : bgDark,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: cardBorder),
                        ),
                        child: qrisBytes != null
                            ? ConstrainedBox(
                                constraints: const BoxConstraints(maxHeight: 240),
                                child: Image.memory(
                                  qrisBytes,
                                  fit: BoxFit.contain,
                                ),
                              )
                            : Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(height: 16),
                                  Icon(
                                    Icons.qr_code_scanner_rounded,
                                    color: textDim,
                                    size: 46,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'QRIS Belum Di-setup',
                                    style: TextStyle(
                                      color: textWhite,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Silakan unggah gambar QR Code QRIS bengkel dari galeri.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: textDim, fontSize: 11),
                                  ),
                                  const SizedBox(height: 16),
                                ],
                              ),
                      ),
                      const SizedBox(height: 18),

                      Row(
                        children: [
                          if (qrisBytes != null) ...[
                            Expanded(
                              flex: 4,
                              child: OutlinedButton(
                                onPressed: isSaving
                                    ? null
                                    : () async {
                                        setModalState(() => isSaving = true);
                                        try {
                                          await QrisService().clearQrisImage();
                                          if (mounted) {
                                            PopupNotifikasi.success(
                                              this.context,
                                              'QR Code QRIS berhasil dihapus.',
                                            );
                                          }
                                        } catch (e) {
                                          if (mounted) {
                                            PopupNotifikasi.error(
                                              this.context,
                                              'Gagal menghapus QRIS: $e',
                                            );
                                          }
                                        } finally {
                                          if (modalCtx.mounted) {
                                            setModalState(() => isSaving = false);
                                          }
                                        }
                                      },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: accentRed,
                                  side: BorderSide(color: accentRed.withValues(alpha: 0.6)),
                                  padding: const EdgeInsets.symmetric(vertical: 13),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  'Hapus',
                                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            flex: 7,
                            child: ElevatedButton.icon(
                              onPressed: isSaving
                                  ? null
                                  : () async {
                                      try {
                                        final picker = ImagePicker();
                                        final XFile? picked = await picker.pickImage(
                                          source: ImageSource.gallery,
                                          maxWidth: 1600,
                                          maxHeight: 1600,
                                          imageQuality: 100,
                                        );
                                        if (picked == null) return;
                                        final bytes = await picked.readAsBytes();
                                        if (bytes.isEmpty) return;

                                        if (modalCtx.mounted) {
                                          setModalState(() => isSaving = true);
                                        }
                                        await QrisService().updateQrisImage(
                                          bytes,
                                          updatedBy: username,
                                        );
                                        if (mounted) {
                                          PopupNotifikasi.success(
                                            this.context,
                                            'QR Code QRIS berhasil diperbarui di Firebase!',
                                          );
                                        }
                                      } catch (e) {
                                        if (mounted) {
                                          PopupNotifikasi.error(
                                            this.context,
                                            'Gagal mengunggah QR Code: $e',
                                          );
                                        }
                                      } finally {
                                        if (modalCtx.mounted) {
                                          setModalState(() => isSaving = false);
                                        }
                                      }
                                    },
                              icon: isSaving
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.upload_rounded, size: 18),
                              label: Text(
                                qrisBytes != null ? 'Ganti QR Code' : 'Upload QR Code',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: accentRed,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 13),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 0,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildBackupCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cardBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pencadangan Data Basis Data',
            style: TextStyle(
              color: textWhite,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Cadangan otomatis aktif setiap hari pukul 00:00 WIB',
            style: TextStyle(
              color: accentGreen,
              fontSize: 9.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton(VoidCallback onLogout) {
    return InkWell(
      onTap: onLogout,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AdaptiveColor.resolve(context, Color(0xFF181013)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: accentRed, width: 1.2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.logout_rounded, color: accentRed, size: 17),
            SizedBox(width: 8),
            Text(
              'Keluar Akun',
              style: TextStyle(
                color: accentRed,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
