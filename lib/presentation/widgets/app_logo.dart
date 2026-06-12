// 📍 المسار: lib/presentation/widgets/app_logo.dart

import 'package:flutter/material.dart';

/// شعار التطبيق - يستخدم في كل مكان (بدون مربع، بس صورة)
class AppLogo extends StatelessWidget {
  final double size;

  const AppLogo({
    super.key,
    this.size = 100,
    bool showShadow = true, // كان موجود للتوافق
    BorderRadius? borderRadius,
    bool useGradientBackground = true,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/icons/ic_launcher_foreground.png',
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

/// شعار صغير (للـ AppBar)
class AppLogoSmall extends StatelessWidget {
  final double size;

  const AppLogoSmall({
    super.key,
    this.size = 100,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/icons/ic_launcher_foreground.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Icon(
        Icons.fitness_center,
        color: Colors.white,
        size: size,
      ),
    );
  }
}