import 'package:flutter/services.dart';

/// مساعد للاهتزاز عند التفاعل مع التطبيق
class HapticHelper {
  HapticHelper._();

  /// اهتزاز خفيف - للأزرار العادية
  static void light() {
    HapticFeedback.lightImpact();
  }

  /// اهتزاز متوسط - للأحداث المهمة
  static void medium() {
    HapticFeedback.mediumImpact();
  }

  /// اهتزاز قوي - للتأكيدات الكبيرة
  static void heavy() {
    HapticFeedback.heavyImpact();
  }

  /// اهتزاز نجاح - للأحداث الإيجابية
  static void success() {
    HapticFeedback.mediumImpact();
    Future.delayed(const Duration(milliseconds: 100), () {
      HapticFeedback.lightImpact();
    });
  }

  /// اهتزاز اختيار - عند التشييك
  static void selection() {
    HapticFeedback.selectionClick();
  }

  /// اهتزاز خطأ - عند الأخطاء
  static void error() {
    HapticFeedback.heavyImpact();
    Future.delayed(const Duration(milliseconds: 100), () {
      HapticFeedback.heavyImpact();
    });
  }
}