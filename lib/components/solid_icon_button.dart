import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Tombol/tile ikon dengan gaya seragam.
/// Mode cerah: latar warna solid penuh + ikon putih + border lebih tua.
/// Mode gelap: tetap gaya tint lembut dengan ikon berwarna.
///
/// Set [soft] untuk kontrol netral kecil (mis. pengatur jumlah): latar
/// permukaan lembut dengan ikon berwarna, di kedua mode.
class SolidIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;
  final double radius;
  final VoidCallback? onTap;
  final bool soft;

  const SolidIconButton({
    super.key,
    required this.icon,
    required this.color,
    this.size = 32,
    this.iconSize = 16,
    this.radius = 8,
    this.onTap,
    this.soft = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool isLight = AdaptiveColor.isLight(context);

    final Color background;
    final Color border;
    final Color foreground;

    if (soft) {
      background = AdaptiveColor.surface(
        context,
        const Color(0xFF161A24),
        lightColor: const Color(0xFFF1F3F7),
      );
      border = AdaptiveColor.resolve(context, const Color(0xFF222634));
      foreground = color;
    } else {
      background = isLight ? color : color.withValues(alpha: 0.16);
      border = isLight
          ? AdaptiveColor.darken(color)
          : color.withValues(alpha: 0.6);
      foreground = isLight ? Colors.white : color;
    }

    final Widget tile = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border, width: 1),
      ),
      child: Center(
        child: Icon(icon, color: foreground, size: iconSize),
      ),
    );

    if (onTap == null) return tile;
    return GestureDetector(onTap: onTap, child: tile);
  }
}
