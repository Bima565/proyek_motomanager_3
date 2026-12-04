import 'package:flutter/material.dart';

enum StatusBadgeTone { success, warning, danger, info, neutral }

/// Badge status seragam MotoManage.
/// Mode cerah: latar solid penuh, border lebih tua, teks putih.
/// Mode gelap: tetap gaya tint lembut dengan teks berwarna.
class StatusBadge extends StatelessWidget {
  final String label;
  final StatusBadgeTone tone;
  final double fontSize;
  final EdgeInsetsGeometry padding;
  final double radius;
  final FontWeight fontWeight;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.fontSize = 9,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    this.radius = 6,
    this.fontWeight = FontWeight.w700,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final Color base = _baseColor(tone);
    final Color border = _borderColor(tone);

    final Color background = isLight ? base : base.withValues(alpha: 0.16);
    final Color borderColor = isLight ? border : base.withValues(alpha: 0.6);
    final Color textColor = isLight ? Colors.white : base;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: textColor, size: fontSize + 1.5),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: fontSize,
              fontWeight: fontWeight,
            ),
          ),
        ],
      ),
    );
  }

  static Color _baseColor(StatusBadgeTone tone) {
    switch (tone) {
      case StatusBadgeTone.success:
        return const Color(0xFF22C55E);
      case StatusBadgeTone.warning:
        return const Color(0xFFF59E0B);
      case StatusBadgeTone.danger:
        return const Color(0xFFEF4444);
      case StatusBadgeTone.info:
        return const Color(0xFF3B82F6);
      case StatusBadgeTone.neutral:
        return const Color(0xFF64748B);
    }
  }

  static Color _borderColor(StatusBadgeTone tone) {
    switch (tone) {
      case StatusBadgeTone.success:
        return const Color(0xFF166534);
      case StatusBadgeTone.warning:
        return const Color(0xFFB45309);
      case StatusBadgeTone.danger:
        return const Color(0xFF991B1B);
      case StatusBadgeTone.info:
        return const Color(0xFF1E40AF);
      case StatusBadgeTone.neutral:
        return const Color(0xFF334155);
    }
  }
}
