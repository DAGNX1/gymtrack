import 'package:intl/intl.dart';

class Helpers {
  Helpers._();

  /// تنسيق التاريخ (yyyy/MM/dd)
  static String formatDate(DateTime date) {
    return DateFormat('yyyy/MM/dd').format(date);
  }

  /// تنسيق التاريخ بالعربي
  static String formatDateArabic(DateTime date) {
    return DateFormat('dd MMMM yyyy', 'ar').format(date);
  }

  /// تنسيق المدة (س ودقايق)
  static String formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    if (hours > 0) {
      return '${hours}س ${minutes}د';
    }
    return '$minutes دقيقة';
  }

  /// تنسيق الوزن (يشيل الصفر الزيادة)
  static String formatWeight(double weight) {
    if (weight == weight.roundToDouble()) {
      return weight.toInt().toString();
    }
    return weight.toStringAsFixed(1);
  }

  /// تنسيق التايمر (MM:SS)
  static String formatTimer(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}