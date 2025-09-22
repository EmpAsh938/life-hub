import 'package:flutter/material.dart';

/// Enum to select which logo to display
enum AppLogoType { full, just }

/// A reusable widget to display the app logo (full or just logo)
class AppLogo extends StatelessWidget {
  final AppLogoType type;
  final double? width;
  final double? height;
  final BoxFit fit;

  const AppLogo({
    super.key,
    this.type = AppLogoType.full,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    String assetName = type == AppLogoType.full
        ? 'assets/images/lifehub_full.png'
        : 'assets/images/lifehub.png';
    return Image.asset(assetName, width: width, height: height, fit: fit);
  }
}
