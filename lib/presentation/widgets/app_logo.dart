import 'package:flutter/material.dart';
import '../../config/constants/asset_paths.dart';

class AppLogo extends StatelessWidget {
  final double size;
  final bool showShadow;

  const AppLogo({
    super.key,
    this.size = 100,
    this.showShadow = true,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      AssetPaths.icLauncher,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Icon(
        Icons.fitness_center,
        size: size,
        color: Colors.white,
      ),
    );
  }
}