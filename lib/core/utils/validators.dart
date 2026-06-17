import '../../config/constants/app_constants.dart';

class Validators {
  Validators._();

  static String? username(String? value) {
    if (value == null || value.trim().isEmpty) return 'اكتب اسمك';
    if (value.trim().length < AppConstants.minUsernameLength) {
      return 'الاسم قصير جداً (${AppConstants.minUsernameLength} حروف على الأقل)';
    }
    if (value.trim().length > AppConstants.maxUsernameLength) {
      return 'الاسم طويل جداً (${AppConstants.maxUsernameLength} حرف كحد أقصى)';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'أدخل البريد الإلكتروني';
    }
    if (!value.contains('@') || !value.contains('.')) {
      return 'بريد إلكتروني غير صالح';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'أدخل كلمة المرور';
    if (value.length < 6) {
      return 'كلمة المرور لازم تكون 6 حروف على الأقل';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) return 'أكد كلمة المرور';
    if (value != password) return 'كلمة المرور غير متطابقة';
    return null;
  }

  static String? weight(String? value) {
    if (value == null || value.isEmpty) return 'الوزن مطلوب';
    final w = double.tryParse(value);
    if (w == null) return 'أدخل رقم صحيح';
    if (w < AppConstants.minWeight || w > AppConstants.maxWeight) {
      return 'الوزن بين ${AppConstants.minWeight} و ${AppConstants.maxWeight} كجم';
    }
    return null;
  }

  static String? height(String? value) {
    if (value == null || value.isEmpty) return 'الطول مطلوب';
    final h = double.tryParse(value);
    if (h == null) return 'أدخل رقم صحيح';
    if (h < AppConstants.minHeight || h > AppConstants.maxHeight) {
      return 'الطول بين ${AppConstants.minHeight} و ${AppConstants.maxHeight} سم';
    }
    return null;
  }
}