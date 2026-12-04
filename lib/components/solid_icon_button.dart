import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Tombol/tile ikon dengan gaya seragam.
/// Mode cerah: latar warna solid penuh + ikon putih + border lebih tua.
/// Mode gelap: tetap gaya tint lembut dengan ikon berwarna.
class SolidIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;
  final double radius;
  final VoidCallback? onTap;

  const SolidIconButton({
    super.key,
    required this.icon,
    required this.color,
    this.size = 32,
    this.iconSize = 16,
    this.radius = 8,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isLight = AdaptiveColor.isLight(context);

    final Widget tile = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isLight ? color : color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: isLight
              ? AdaptiveColor.darken(color)
              : color.withValues(alpha: 0.6),
          width: 1,
        ),
      ),
      child: Center(
        child: Icon(
          icon,
          color: isLight ? Colors.white : color,
          size: iconSize,
        ),
      ),
    );

    if (onTap == null) return tile;
    return GestureDetector(onTap: onTap, child: tile);
  }
}
