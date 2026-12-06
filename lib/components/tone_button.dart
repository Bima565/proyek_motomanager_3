import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Tombol berlabel dengan gaya seragam MotoManage.
///
/// Aturan warna mengikuti [SolidIconButton] dan [StatusBadge]:
/// - Mode cerah: latar warna solid penuh, teks/ikon putih, border lebih tua.
/// - Mode gelap: latar tint lembut, teks/ikon berwarna, border berwarna.
///
/// Dipakai untuk tombol aksi kecil seperti RIWAYAT, EDIT, atau filter chip,
/// supaya tidak lagi tampil pucat (putih + border tipis) di mode cerah.
class ToneButton extends StatelessWidget {
  final String label;
  final IconData? icon;

  /// Warna aksen. Bila null, tombol memakai gaya netral (tanpa isi warna).
  final Color? color;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final double radius;
  final double? width;
  final MainAxisSize mainAxisSize;

  const ToneButton({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    this.fontSize = 11,
    this.radius = 8,
    this.width,
    this.mainAxisSize = MainAxisSize.min,
  }) : _neutral = false;

  /// Tombol tanpa warna aksen: latar permukaan, border tipis, teks redup.
  const ToneButton.neutral({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    this.fontSize = 11,
    this.radius = 8,
    this.width,
    this.mainAxisSize = MainAxisSize.min,
  })  : color = null,
        _neutral = true;

  final bool _neutral;

  @override
  Widget build(BuildContext context) {
    final bool isLight = AdaptiveColor.isLight(context);

    final Color background;
    final Color border;
    final Color foreground;

    if (_neutral) {
      background = AdaptiveColor.surface(
        context,
        const Color(0xFF151821),
        lightColor: const Color(0xFFF1F3F7),
      );
      border = AdaptiveColor.resolve(context, const Color(0xFF222634));
      foreground = AdaptiveColor.resolve(context, const Color(0xFF64748B));
    } else {
      final Color accent = color!;
      background = isLight ? accent : accent.withValues(alpha: 0.16);
      border = isLight
          ? AdaptiveColor.darken(accent)
          : accent.withValues(alpha: 0.6);
      foreground = isLight ? Colors.white : accent;
    }

    final Widget labelText = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: foreground,
        fontSize: fontSize,
        fontWeight: FontWeight.bold,
      ),
    );

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        padding: padding,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: border, width: 1),
        ),
        child: Row(
          mainAxisSize: mainAxisSize,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, color: foreground, size: fontSize + 3),
              const SizedBox(width: 5),
            ],
            // Flexible hanya aman bila Row mendapat lebar terbatas. Chip di dalam
            // scroll horizontal memiliki lebar tak terbatas, jadi pakai teks polos.
            if (mainAxisSize == MainAxisSize.max)
              Flexible(child: labelText)
            else
              labelText,
          ],
        ),
      ),
    );
  }
}
