class ExerciseSet {
  final int setNumber;
  final double weight;
  final int reps;

  const ExerciseSet({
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

  factory ExerciseSet.fromMap(Map<String, dynamic> map) {
    return ExerciseSet(
      setNumber: (map['setNumber'] as num?)?.toInt() ?? 0,
      weight: (map['weight'] as num?)?.toDouble() ?? 0,
      reps: (map['reps'] as num?)?.toInt() ?? 0,
    );
  }
}

class ExerciseLog {
  final String id;
  final String exerciseName;
  final String muscleGroup;
  final List<ExerciseSet> sets;
  final String? notes;

  const ExerciseLog({
    required this.id,
    required this.exerciseName,
    required this.muscleGroup,
    required this.sets,
    this.notes,
  });

  double get maxWeight {
    if (sets.isEmpty) return 0;
    return sets.map((s) => s.weight).reduce((a, b) => a > b ? a : b);
  }

  double get totalVolume {
    return sets.fold<double>(0, (sum, s) => sum + (s.weight * s.reps));
  }

  int get totalReps {
    return sets.fold<int>(0, (sum, s) => sum + s.reps);
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'exerciseName': exerciseName,
      'muscleGroup': muscleGroup,
      'sets': sets.map((s) => s.toMap()).toList(),
      'notes': notes,
    };
  }

  factory ExerciseLog.fromMap(Map<String, dynamic> map) {
    return ExerciseLog(
      id: map['id'] as String? ?? '',
      exerciseName: map['exerciseName'] as String? ?? '',
      muscleGroup: map['muscleGroup'] as String? ?? '',
      sets: (map['sets'] as List<dynamic>?)
          ?.map((s) =>
          ExerciseSet.fromMap(s as Map<String, dynamic>))
          .toList() ??
          [],
      notes: map['notes'] as String?,
    );
  }
}