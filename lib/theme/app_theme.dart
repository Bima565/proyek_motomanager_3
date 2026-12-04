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

  static Color _toLight(Color color) {
    if (color.a == 0) return color;

    final hsl = HSLColor.fromColor(color);
    final double saturation = hsl.saturation;
    final double lightness = hsl.lightness;

    HSLColor result;
    if (saturation <= 0.30) {
      // Warna netral/abu-abu: balik terang-gelapnya.
      result = hsl
          .withSaturation(0)
          .withLightness((0.965 - lightness * 0.93).clamp(0.0, 1.0));
    } else if (lightness < 0.30) {
      // Latar berwarna gelap (mis. hijau tua) -> jadi tint terang.
      result = hsl
          .withSaturation((saturation * 0.55).clamp(0.0, 0.60))
          .withLightness(0.90);
    } else {
      // Warna aksen/teks berwarna -> sedikit digelapkan agar kontras.
      result = hsl.withLightness((lightness * 0.82).clamp(0.32, 0.46));
    }

    return result.toColor().withValues(alpha: color.a);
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
      dividerColor: isDark ? const Color(0xFF222634) : const Color(0xFFE2E5EC),
    );
  }
}
