import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mode tema yang bisa dipilih pengguna.
enum AppThemeMode { light, dark, system }

extension AppThemeModeInfo on AppThemeMode {
  String get label {
    switch (this) {
      case AppThemeMode.light:
        return 'Cerah';
      case AppThemeMode.dark:
        return 'Gelap';
      case AppThemeMode.system:
        return 'Otomatis';
    }
  }

  String get description {
    switch (this) {
      case AppThemeMode.light:
        return 'Selalu tampil cerah';
      case AppThemeMode.dark:
        return 'Selalu tampil gelap';
      case AppThemeMode.system:
        return 'Mengikuti pengaturan HP';
    }
  }

  IconData get icon {
    switch (this) {
      case AppThemeMode.light:
        return Icons.light_mode_rounded;
      case AppThemeMode.dark:
        return Icons.dark_mode_rounded;
      case AppThemeMode.system:
        return Icons.brightness_auto_rounded;
    }
  }
}

/// Menyimpan dan membagikan mode tema aktif ke seluruh aplikasi.
class ThemeController extends ChangeNotifier {
  ThemeController._();

  static final ThemeController instance = ThemeController._();

  static const String _prefKey = 'app_theme_mode';

  AppThemeMode _mode = AppThemeMode.system;
  AppThemeMode get mode => _mode;

  ThemeMode get themeMode {
    switch (_mode) {
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
      case AppThemeMode.system:
        return ThemeMode.system;
    }
  }

  /// Membaca preferensi tema yang tersimpan sebelumnya.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString(_prefKey);
      if (stored != null) {
        _mode = AppThemeMode.values.firstWhere(
          (e) => e.name == stored,
          orElse: () => AppThemeMode.system,
        );
        notifyListeners();
      }
    } catch (_) {
      // Abaikan bila penyimpanan lokal tidak tersedia.
    }
  }

  /// Mengubah mode tema lalu menyimpannya.
  Future<void> setMode(AppThemeMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, mode.name);
    } catch (_) {
      // Abaikan bila penyimpanan lokal tidak tersedia.
    }
  }
}

/// Mengubah warna yang ditulis untuk tema gelap menjadi warna yang sesuai
/// untuk tema terang.
///
/// Seluruh halaman MotoManage ditulis dengan palet gelap. Helper ini menjaga
/// warna latar, kartu, border, teks, dan aksen tetap kontras saat pengguna
/// memilih mode terang, tanpa harus menulis ulang setiap widget.
class AdaptiveColor {
  AdaptiveColor._();

  /// Brightness global untuk pemakaian di luar BuildContext (mis. CustomPainter).
  static bool isDark = true;

  /// Dipakai di dalam widget: sekaligus mendaftarkan dependensi ke tema
  /// sehingga widget otomatis di-render ulang saat tema berubah.
  static Color resolve(BuildContext context, Color darkColor) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? darkColor : _toLight(darkColor);
  }

  /// Dipakai pada konteks tanpa BuildContext (CustomPainter).
  static Color resolveStatic(Color darkColor) {
    return isDark ? darkColor : _toLight(darkColor);
  }

  /// Varian warna dengan alpha. Pada mode gelap alpha dipertahankan, sedangkan
  /// pada mode terang transparansi dikurangi (warna dibuat lebih pekat /
  /// solid) supaya tidak terlihat tembus pandang.
  static Color alpha(BuildContext context, Color color, double alpha) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? color.withValues(alpha: alpha) : _solidTint(color, alpha);
  }

  static Color alphaStatic(Color color, double alpha) {
    return isDark ? color.withValues(alpha: alpha) : _solidTint(color, alpha);
  }

  /// Warna permukaan solid tanpa transparansi. Mode terang memakai putih
  /// bersih (seperti kartu/avatar referensi desain), mode gelap tetap.
  static Color surface(
    BuildContext context,
    Color darkColor, {
    Color lightColor = Colors.white,
  }) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkColor
        : lightColor;
  }

  /// True jika aplikasi sedang memakai mode cerah.
  static bool isLight(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light;

  /// Membuat versi lebih gelap dari sebuah warna (untuk border tegas).
  static Color darken(Color color, [double factor = 0.55]) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness((hsl.lightness * factor).clamp(0.0, 1.0))
        .toColor();
  }

  static Color _solidTint(Color color, double alpha) {
    if (alpha <= 0) return color.withValues(alpha: 0);
    // Latar tint lembut -> putih solid (bukan transparan/pudar).
    if (alpha < 0.30) return Colors.white;
    // Border/garis dan warna kuat -> warna penuh solid & tajam.
    return color;
  }

  /// Warna latar notifikasi (snackbar). Di mode gelap dipertahankan, di mode
  /// terang dibuat lebih pekat/tajam agar teks putih tetap jelas.
  static Color snackBar(BuildContext context, Color darkColor) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    if (dark) return darkColor;
    final hsl = HSLColor.fromColor(darkColor);
    // Merah tetap sama seperti mode gelap untuk menjaga identitas warna.
    if (hsl.hue <= 16 || hsl.hue >= 344) return darkColor;
    return hsl
        .withSaturation((hsl.saturation * 1.8).clamp(0.0, 1.0))
        .withLightness(0.30)
        .toColor();
  }

  static Color _toLight(Color color) {
    final double originalAlpha = color.a;
    if (originalAlpha == 0) return color;

    final hsl = HSLColor.fromColor(color);
    final double saturation = hsl.saturation;
    final double lightness = hsl.lightness;
    // Merah aksen dipertahankan persis seperti mode gelap (identitas UI).
    final bool isBrandRed = saturation > 0.30 &&
        lightness >= 0.30 &&
        (hsl.hue <= 16 || hsl.hue >= 344);

    HSLColor result;
    if (saturation <= 0.30) {
      // Warna netral/abu-abu: pisahkan latar, teks, dan putih murni.
      final double newLightness;
      if (lightness <= 0.02 && originalAlpha < 1.0) {
        // Hitam transparan (mis. Colors.black54) tetap gelap sebagai teks.
        newLightness = 0.08;
      } else if (lightness >= 0.985) {
        // Putih murni -> teks gelap.
        newLightness = 0.06;
      } else if (lightness >= 0.90) {
        // Abu-abu sangat terang (mis. placeholder) -> tetap terang.
        newLightness = 0.94;
      } else if (lightness < 0.09) {
        // Latar halaman -> abu-abu terang bersih.
        newLightness = 0.925;
      } else if (lightness < 0.15) {
        // Permukaan kartu -> putih bersih (gaya desain referensi).
        newLightness = 0.985;
      } else if (lightness < 0.40) {
        // Border / elemen naik -> abu-abu tegas dan jelas.
        newLightness = 0.78;
      } else {
        // Teks netral terang -> gelap dengan kontras tinggi.
        newLightness = (0.10 + (1.0 - lightness) * 0.35).clamp(0.0, 0.60);
      }
      result = hsl.withSaturation(0).withLightness(newLightness);
    } else if (lightness < 0.30) {
      if (lightness < 0.18) {
        // Latar/tile berwarna gelap -> permukaan putih solid.
        result = hsl.withSaturation(0).withLightness(0.985);
      } else {
        // Border/elemen aksen berwarna -> warna solid penuh dan tajam.
        result = hsl
            .withSaturation((saturation < 0.60 ? 0.85 : 1.0))
            .withLightness(0.50);
      }
    } else {
      // Warna aksen/teks berwarna -> lebih pekat (~95%) dan kontras.
      // Merah brand tidak diubah agar identitas warna MotoManage tetap.
      if (isBrandRed) {
        result = hsl;
      } else {
        result = hsl
            .withSaturation((saturation * 1.3).clamp(0.0, 1.0))
            .withLightness((lightness * 0.60).clamp(0.26, 0.38));
      }
    }

    final Color solid = result.toColor();

    // Merah opaque dikembalikan persis (tanpa pergeseran warna).
    if (isBrandRed && originalAlpha >= 1.0) return color;

    // Warna yang sudah mengandung transparansi dibuat lebih pekat agar tidak
    // terlihat tembus pandang pada mode terang.
    if (originalAlpha < 1.0) {
      final double boosted = (originalAlpha * 1.7 + 0.18).clamp(0.0, 1.0);
      return Color.alphaBlend(solid.withValues(alpha: boosted), Colors.white);
    }
    return solid;
  }
}

/// Definisi ThemeData untuk mode terang dan gelap.
class AppTheme {
  AppTheme._();

  static const Color accentRed = Color(0xFFFF1E27);
  static const Color darkBackground = Color(0xFF0F1015);
  static const Color darkSurface = Color(0xFF151821);
  static const Color lightBackground = Color(0xFFF4F5F8);
  static const Color lightSurface = Color(0xFFFFFFFF);

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;

    final ColorScheme scheme = isDark
        ? const ColorScheme.dark(
            primary: accentRed,
            surface: darkSurface,
            onPrimary: Colors.white,
            onSurface: Colors.white,
          )
        : const ColorScheme.light(
            primary: accentRed,
            surface: lightSurface,
            onPrimary: Colors.white,
            onSurface: Color(0xFF1A1D26),
          );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: isDark ? darkBackground : lightBackground,
      canvasColor: isDark ? darkBackground : lightBackground,
      colorScheme: scheme,
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? darkSurface : lightSurface,
        foregroundColor: isDark ? Colors.white : const Color(0xFF1A1D26),
        elevation: 0,
        centerTitle: true,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: accentRed,
        selectionColor: accentRed.withValues(alpha: 0.3),
        selectionHandleColor: accentRed,
      ),
      snackBarTheme: const SnackBarThemeData(
        contentTextStyle: TextStyle(color: Colors.white, fontSize: 13),
        actionTextColor: Colors.white,
      ),
      dividerColor: isDark ? const Color(0xFF222634) : const Color(0xFFE2E5EC),
    );
  }
}
