import 'dart:convert';

// ========================================================
// آخر أداء لكل set
// ========================================================
class LastSetPerformance {
  final int setNumber;
  final double weight;
  final int reps;

  const LastSetPerformance({
    required this.setNumber,
    required this.weight,
    required this.reps,
  });

  Map<String, dynamic> toMap() {
    return {
      'setNumber': setNumber,
      'weight': weight,
      'reps': reps,
    };
  }

  factory LastSetPerformance.fromMap(Map<String, dynamic> map) {
    return LastSetPerformance(
      setNumber: (map['setNumber'] as num?)?.toInt() ?? 1,
      weight: (map['weight'] as num?)?.toDouble() ?? 0,
      reps: (map['reps'] as num?)?.toInt() ?? 0,
    );
  }
}

// ========================================================
// تمرين في الخطة
// ========================================================
class PlannedExercise {
  final String id;
  final String exerciseName;
  final String muscleGroup;
  final int targetSets;
  final double targetWeight;
  final int targetReps;
  final double? lastWeight;
  final int? lastReps;
  final List<LastSetPerformance>? lastSetsPerformance;

  const PlannedExercise({
    required this.id,
    required this.exerciseName,
    required this.muscleGroup,
    required this.targetSets,
    required this.targetWeight,
    required this.targetReps,
    this.lastWeight,
    this.lastReps,
    this.lastSetsPerformance,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'exerciseName': exerciseName,
      'muscleGroup': muscleGroup,
      'targetSets': targetSets,
      'targetWeight': targetWeight,
      'targetReps': targetReps,
      'lastWeight': lastWeight,
      'lastReps': lastReps,
      'lastSetsPerformance':
      lastSetsPerformance?.map((s) => s.toMap()).toList(),
    };
  }

  factory PlannedExercise.fromMap(Map<String, dynamic> map) {
    List<LastSetPerformance>? lastSets;
    final rawLastSets = map['lastSetsPerformance'];
    if (rawLastSets != null && rawLastSets is List) {
      lastSets = rawLastSets
          .map((s) =>
          LastSetPerformance.fromMap(s as Map<String, dynamic>))
          .toList();
    }

    return PlannedExercise(
      id: map['id'] as String? ?? '',
      exerciseName: map['exerciseName'] as String? ?? '',
      muscleGroup: map['muscleGroup'] as String? ?? '',
      targetSets: (map['targetSets'] as num?)?.toInt() ?? 3,
      targetWeight: (map['targetWeight'] as num?)?.toDouble() ?? 0,
      targetReps: (map['targetReps'] as num?)?.toInt() ?? 12,
      lastWeight: (map['lastWeight'] as num?)?.toDouble(),
      lastReps: (map['lastReps'] as num?)?.toInt(),
      lastSetsPerformance: lastSets,
    );
  }

  PlannedExercise copyWith({
    String? exerciseName,
    String? muscleGroup,
    int? targetSets,
    double? targetWeight,
    int? targetReps,
    double? lastWeight,
    int? lastReps,
    List<LastSetPerformance>? lastSetsPerformance,
  }) {
    return PlannedExercise(
      id: id,
      exerciseName: exerciseName ?? this.exerciseName,
      muscleGroup: muscleGroup ?? this.muscleGroup,
      targetSets: targetSets ?? this.targetSets,
      targetWeight: targetWeight ?? this.targetWeight,
      targetReps: targetReps ?? this.targetReps,
      lastWeight: lastWeight ?? this.lastWeight,
      lastReps: lastReps ?? this.lastReps,
      lastSetsPerformance:
      lastSetsPerformance ?? this.lastSetsPerformance,
    );
  }
}

// ========================================================
// خطة يوم
// ========================================================
class DayPlan {
  final String id;
  final int dayOfWeek;
  final String dayName;
  final String workoutName;
  final bool isRestDay;
  final List<PlannedExercise> exercises;
  final int? postponedToDay;

  const DayPlan({
    required this.id,
    required this.dayOfWeek,
    required this.dayName,
    required this.workoutName,
    required this.isRestDay,
    required this.exercises,
    this.postponedToDay,
  });

  /// عدد المجموعات الكلي
  int get totalSets {
    return exercises.fold<int>(0, (sum, e) => sum + e.targetSets);
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'dayOfWeek': dayOfWeek,
      'dayName': dayName,
      'workoutName': workoutName,
      'isRestDay': isRestDay ? 1 : 0,
      'exercises':
      jsonEncode(exercises.map((e) => e.toMap()).toList()),
      'postponedToDay': postponedToDay,
    };
  }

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
          .map((e) =>
          PlannedExercise.fromMap(e as Map<String, dynamic>))
          .toList(),
      postponedToDay: (map['postponedToDay'] as num?)?.toInt(),
    );
  }

  DayPlan copyWith({
    String? workoutName,
    bool? isRestDay,
    List<PlannedExercise>? exercises,
    int? postponedToDay,
    bool clearPostponement = false,
  }) {
    return DayPlan(
      id: id,
      dayOfWeek: dayOfWeek,
      dayName: dayName,
      workoutName: workoutName ?? this.workoutName,
      isRestDay: isRestDay ?? this.isRestDay,
      exercises: exercises ?? this.exercises,
      postponedToDay: clearPostponement
          ? null
          : (postponedToDay ?? this.postponedToDay),
    );
  }

  static const Map<int, String> dayNames = {
    6: 'السبت',
    7: 'الأحد',
    1: 'الاثنين',
    2: 'الثلاثاء',
    3: 'الأربعاء',
    4: 'الخميس',
    5: 'الجمعة',
  };

  static String getDayName(int dayOfWeek) =>
      dayNames[dayOfWeek] ?? 'غير معروف';
}