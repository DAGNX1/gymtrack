class CustomExercise {
  final String id;
  final String userId;
  final String exerciseName;
  final String muscleGroup;
  final String? notes;
  final DateTime createdAt;
  final bool isSynced;

  const CustomExercise({
    required this.id,
    required this.userId,
    required this.exerciseName,
    required this.muscleGroup,
    this.notes,
    required this.createdAt,
    this.isSynced = false,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'userId': userId,
    'exerciseName': exerciseName,
    'muscleGroup': muscleGroup,
    'notes': notes,
    'createdAt': createdAt.toIso8601String(),
    'isSynced': isSynced ? 1 : 0,
  };

  factory CustomExercise.fromMap(Map<String, dynamic> map) {
    return CustomExercise(
      id: map['id'] as String,
      userId: map['userId'] as String,
      exerciseName: map['exerciseName'] as String,
      muscleGroup: map['muscleGroup'] as String,
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      isSynced: map['isSynced'] == 1,
    );
  }

  CustomExercise copyWith({
    String? exerciseName,
    String? muscleGroup,
    String? notes,
    bool? isSynced,
  }) {
    return CustomExercise(
      id: id,
      userId: userId,
      exerciseName: exerciseName ?? this.exerciseName,
      muscleGroup: muscleGroup ?? this.muscleGroup,
      notes: notes ?? this.notes,
      createdAt: createdAt,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}