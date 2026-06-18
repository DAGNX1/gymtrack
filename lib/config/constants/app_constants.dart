class AppConstants {
  AppConstants._();

  static const int defaultRestDuration = 120;
  static const int syncHour = 2;

  static const int minUsernameLength = 2;
  static const int maxUsernameLength = 30;
  static const double minWeight = 30.0;
  static const double maxWeight = 250.0;
  static const double minHeight = 100.0;
  static const double maxHeight = 250.0;

  // ⭐ نسيب بس المجموعات العضلية للاختيار منها
  static const List<String> muscleGroups = [
    'صدر',
    'ظهر',
    'أكتاف',
    'باي',
    'تراي',
    'أرجل',
    'بطن',
    'كارديو',
  ];
}