import 'package:flutter/material.dart';

/// مساعد للتعامل مع أحجام الشاشات المختلفة
class Responsive {
  Responsive._();

  // أحجام الشاشات الأساسية
  static const double mobileBreakpoint = 600;
  static const double tabletBreakpoint = 900;

  /// هل الجهاز موبايل صغير؟
  static bool isSmallMobile(BuildContext context) {
    return MediaQuery.of(context).size.width < 360;
  }

  /// هل الجهاز موبايل؟
  static bool isMobile(BuildContext context) {
    return MediaQuery.of(context).size.width < mobileBreakpoint;
  }

  /// هل الجهاز تابلت؟
  static bool isTablet(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= mobileBreakpoint && width < tabletBreakpoint;
  }

  /// عرض الشاشة
  static double width(BuildContext context) {
    return MediaQuery.of(context).size.width;
  }

  /// طول الشاشة
  static double height(BuildContext context) {
    return MediaQuery.of(context).size.height;
  }

  /// حجم خط متجاوب مع الشاشة
  static double fontSize(BuildContext context, double baseSize) {
    final width = MediaQuery.of(context).size.width;
    if (width < 360) {
      return baseSize * 0.85;
    } else if (width < 400) {
      return baseSize * 0.95;
    } else if (width > 600) {
      return baseSize * 1.1;
    }
    return baseSize;
  }

  /// مسافة متجاوبة
  static double spacing(BuildContext context, double baseSpacing) {
    final width = MediaQuery.of(context).size.width;
    if (width < 360) {
      return baseSpacing * 0.8;
    } else if (width > 600) {
      return baseSpacing * 1.2;
    }
    return baseSpacing;
  }

  /// padding متجاوب
  static EdgeInsets pagePadding(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 360) {
      return const EdgeInsets.all(12);
    } else if (width > 600) {
      return const EdgeInsets.all(24);
    }
    return const EdgeInsets.all(16);
  }

  /// عرض الكارت
  static double cardWidth(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width > 600) {
      return 600;
    }
    return width;
  }
}