import 'dart:typed_data';

import 'package:crop_your_image/crop_your_image.dart';
import 'package:flutter/material.dart';

import 'popup_notifkasi.dart';
import '../theme/app_theme.dart';

/// Halaman untuk memotong (crop) foto profil sebelum dikompres & diunggah.
class ProfileImageCropPage extends StatefulWidget {
  final Uint8List imageBytes;

  const ProfileImageCropPage({super.key, required this.imageBytes});

  static Future<Uint8List?> show(
    BuildContext context,
    Uint8List imageBytes,
  ) {
    return Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(
        builder: (_) => ProfileImageCropPage(imageBytes: imageBytes),
      ),
    );
  }

  @override
  State<ProfileImageCropPage> createState() => _ProfileImageCropPageState();
}

class _ProfileImageCropPageState extends State<ProfileImageCropPage> {
  final CropController _controller = CropController();
  bool _isCropping = false;

  Color get _background => AdaptiveColor.resolve(context, const Color(0xFF0E1015));
  Color get _accentRed => AdaptiveColor.resolve(context, const Color(0xFFFF1E27));
  Color get _textWhite => AdaptiveColor.resolve(context, const Color(0xFFFFFFFF));

  void _handleCropped(CropResult result) {
    if (!mounted) return;
    if (result is CropSuccess) {
      Navigator.of(context).pop(result.croppedImage);
    } else if (result is CropFailure) {
      setState(() => _isCropping = false);
      PopupNotifikasi.error(context, 'Gagal memotong gambar: ${result.cause}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: AdaptiveColor.resolve(context, const Color(0xFF151821)),
        foregroundColor: _textWhite,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Atur Foto Profil',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Crop(
                    image: widget.imageBytes,
                    controller: _controller,
                    aspectRatio: 1,
                    withCircleUi: true,
                    interactive: true,
                    maskColor: Colors.black.withValues(alpha: 0.6),
                    baseColor: Colors.black,
                    progressIndicator: CircularProgressIndicator(
                      color: _accentRed,
                    ),
                    onCropped: _handleCropped,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isCropping
                      ? null
                      : () {
                          setState(() => _isCropping = true);
                          _controller.crop();
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accentRed,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isCropping
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Gunakan Foto',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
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
