import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Standard ISO/IEC 18004 QR code renderer powered by `qr_flutter`.
class DynamicQrCode extends StatelessWidget {
  final String data;
  final double size;
  final Color darkColor;
  final Color lightColor;

  const DynamicQrCode({
    super.key,
    required this.data,
    this.size = 200,
    this.darkColor = const Color(0xFF0F172A),
    this.lightColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: lightColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: QrImageView(
        data: data,
        version: QrVersions.auto,
        size: size,
        padding: const EdgeInsets.all(8),
        backgroundColor: lightColor,
        errorCorrectionLevel: QrErrorCorrectLevel.M,
        eyeStyle: QrEyeStyle(
          eyeShape: QrEyeShape.square,
          color: darkColor,
        ),
        dataModuleStyle: QrDataModuleStyle(
          dataModuleShape: QrDataModuleShape.square,
          color: darkColor,
        ),
      ),
    );
  }
}
