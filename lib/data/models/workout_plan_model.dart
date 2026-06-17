import 'dart:convert';
import 'workout_template_model.dart';

// ⭐ استخدام TemplateExercise بدل PlannedExercise (مش محتاجين تكرار)
typedef PlannedExercise = TemplateExercise;

class DayPlan {
  final String id;
  final int dayOfWeek;
  final String dayName;
  final String workoutName;
  final bool isRestDay;
  final List<TemplateExercise> exercises;
  final int? postponedToDay;
  final bool isSynced;

  const DayPlan({
    required this.id,
    required this.dayOfWeek,
    required this.dayName,
    required this.workoutName,
    required this.isRestDay,
    required this.exercises,
    this.postponedToDay,
    this.isSynced = false,
  });

  int get totalSets =>
      exercises.fold<int>(0, (sum, e) => sum + e.targetSets);

  Map<String, dynamic> toMap() => {
    'id': id,
    'dayOfWeek': dayOfWeek,
    'dayName': dayName,
    'workoutName': workoutName,
    'isRestDay': isRestDay ? 1 : 0,
    'exercises': jsonEncode(exercises.map((e) => e.toMap()).toList()),
    'updatedAt': DateTime.now().toIso8601String(),
    'postponedToDay': postponedToDay,
    'isSynced': isSynced ? 1 : 0,
  };

  factory DayPlan.fromMap(Map<String, dynamic> map) {
    List<dynamic> exercisesList;
    final rawExercises = map['exercises'];
    if (rawExercises is String) {
      exercisesList = jsonDecode(rawExercises) as List<dynamic>;
    } else if (rawExercises is List) {
      exercisesList = rawExercises;
    } else {
      exercisesList = [];
    }

    return DayPlan(
      id: map['id'] as String? ?? '',
      dayOfWeek: (map['dayOfWeek'] as num?)?.toInt() ?? 6,
      dayName: map['dayName'] as String? ?? '',
      workoutName: map['workoutName'] as String? ?? '',
      isRestDay: map['isRestDay'] == 1 || map['isRestDay'] == true,
      exercises: exercisesList
          .map((e) => TemplateExercise.fromMap(e as Map<String, dynamic>))
          .toList(),
      postponedToDay: (map['postponedToDay'] as num?)?.toInt(),
      isSynced: map['isSynced'] == 1,
    );
  }

  DayPlan copyWith({
    String? workoutName,
    bool? isRestDay,
    List<TemplateExercise>? exercises,
    int? postponedToDay,
    bool? isSynced,
    bool clearPostponement = false,
  }) {
    return DayPlan(
      id: id,
      dayOfWeek: dayOfWeek,
      dayName: dayName,
      workoutName: workoutName ?? this.workoutName,
      isRestDay: isRestDay ?? this.isRestDay,
      exercises: exercises ?? this.exercises,
      postponedToDay:
      clearPostponement ? null : (postponedToDay ?? this.postponedToDay),
      isSynced: isSynced ?? this.isSynced,
    );
  }

  static const Map<int, String> dayNames = {
    6: 'السبت', 7: 'الأحد', 1: 'الاثنين',
    2: 'الثلاثاء', 3: 'الأربعاء', 4: 'الخميس', 5: 'الجمعة',
  };

  static String getDayName(int dayOfWeek) =>
      dayNames[dayOfWeek] ?? 'غير معروف';
}