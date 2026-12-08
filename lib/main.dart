import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'hooks/firebase_auth.dart';
import 'hooks/firebase_options.dart';
import 'page/beranda.dart';
import 'page/login.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Muat preferensi tema (terang / gelap / otomatis) sebelum UI tampil.
  await ThemeController.instance.load();

  Map<String, dynamic>? initialUserData;
  bool isLoggedIn = false;

  try {
    // Load konfigurasi API key dari .env atau compile-time environment
    await DefaultFirebaseOptions.loadEnv();

    // Inisialisasi Firebase dengan konfigurasi multi-platform (Android, Web, dll.)
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Cek sesi login yang tersimpan (cache FirebaseAuth + SharedPreferences)
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      isLoggedIn = true;
      final authService = AuthService();
      initialUserData = await authService.getCachedUserSession();
      try {
        final freshProfile = await authService
            .getCurrentUserProfile()
            .timeout(const Duration(seconds: 2));
        if (freshProfile != null) {
          initialUserData = freshProfile;
        }
      } catch (_) {}
      initialUserData ??= {
        'uid': currentUser.uid,
        'email': currentUser.email ?? '',
        'nama_lengkap': currentUser.displayName ?? 'Pengguna',
        'role': 'Kasir',
      };
    }
  } catch (e, stack) {
    debugPrint('Firebase.initializeApp error: $e');
    debugPrint('$stack');
  }

  // Warna status bar awal, nanti disesuaikan otomatis oleh MaterialApp.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0F1015),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(MotoManageApp(
    isLoggedIn: isLoggedIn,
    initialUserData: initialUserData,
  ));
}

class MotoManageApp extends StatelessWidget {
  final bool isLoggedIn;
  final Map<String, dynamic>? initialUserData;

  const MotoManageApp({
    super.key,
    this.isLoggedIn = false,
    this.initialUserData,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) {
        return MaterialApp(
          title: 'MotoManage',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeController.instance.themeMode,
          builder: (context, child) {
            final bool isDark = Theme.of(context).brightness == Brightness.dark;
            AdaptiveColor.isDark = isDark;

            // Samakan warna status bar & navigation bar dengan tema aktif.
            SystemChrome.setSystemUIOverlayStyle(
              SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness:
                    isDark ? Brightness.light : Brightness.dark,
                systemNavigationBarColor: isDark
                    ? const Color(0xFF0F1015)
                    : const Color(0xFFF4F5F8),
                systemNavigationBarIconBrightness:
                    isDark ? Brightness.light : Brightness.dark,
              ),
            );

            return child ?? const SizedBox.shrink();
          },
          home: isLoggedIn
              ? BerandaPage(userData: initialUserData)
              : const LoginPage(),
        );
      },
    );
  }
}
