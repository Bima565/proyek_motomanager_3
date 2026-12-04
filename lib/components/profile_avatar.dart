import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../services/profile_image_service.dart';

/// Avatar profil yang bisa menampilkan foto dari base64 (upload pengguna),
/// foto akun Google, atau inisial sebagai fallback.
class ProfileAvatar extends StatelessWidget {
  final String initials;
  final String? base64Image;
  final String? imageUrl;
  final double size;
  final Color borderColor;
  final Color backgroundColor;
  final Color textColor;
  final double fontSize;
  final double borderWidth;
  final VoidCallback? onTap;
  final Widget? badge;

  const ProfileAvatar({
    super.key,
    required this.initials,
    this.base64Image,
    this.imageUrl,
    required this.size,
    required this.borderColor,
    required this.backgroundColor,
    required this.textColor,
    required this.fontSize,
    this.borderWidth = 2,
    this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final Uint8List? bytes = ProfileImageService.fromBase64(base64Image);

    Widget avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: backgroundColor,
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: ClipOval(
        child: SizedBox(
          width: size,
          height: size,
          child: _buildContent(bytes),
        ),
      ),
    );

    if (badge != null) {
      avatar = Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(bottom: -2, right: -2, child: badge!),
        ],
      );
    }

    if (onTap != null) {
      avatar = GestureDetector(onTap: onTap, child: avatar);
    }

    return avatar;
  }

  Widget _buildContent(Uint8List? bytes) {
    if (bytes != null) {
      return Image.memory(
        bytes,
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => _buildInitials(),
      );
    }
    if (imageUrl != null && imageUrl!.trim().isNotEmpty) {
      return Image.network(
        imageUrl!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildInitials(),
      );
    }
    return _buildInitials();
  }

  Widget _buildInitials() {
    return Center(
      child: Text(
        initials,
        style: TextStyle(
          color: textColor,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
