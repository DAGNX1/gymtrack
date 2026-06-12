import 'exercise_model.dart';

class WorkoutSession {
  final String id;
  final String userId;
  final DateTime date;
  final String workoutName;
  final List<ExerciseLog> exercises;
  final Duration duration;
  final String? notes;
  final bool isSynced;
  final bool isDraft; // ⭐ جديد

  const WorkoutSession({
    required this.id,
    required this.userId,
    required this.date,
    required this.workoutName,
    required this.exercises,
    required this.duration,
    this.notes,
    this.isSynced = false,
    this.isDraft = false, // ⭐
  });

  double get totalVolume {
    return exercises.fold<double>(0, (sum, e) => sum + e.totalVolume);
  }

  int get totalSets {
    return exercises.fold<int>(0, (sum, e) => sum + e.sets.length);
  }

  int get totalReps {
    return exercises.fold<int>(0, (sum, e) => sum + e.totalReps);
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'date': date.toIso8601String(),
      'workoutName': workoutName,
      'exercises': exercises.map((e) => e.toMap()).toList(),
      'durationMinutes': duration.inMinutes,
      'notes': notes,
      'isSynced': isSynced ? 1 : 0,
      'isDraft': isDraft ? 1 : 0, // ⭐
    };
  }

  factory WorkoutSession.fromMap(Map<String, dynamic> map) {
    return WorkoutSession(
      id: map['id'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      date:
      DateTime.tryParse(map['date'] as String? ?? '') ?? DateTime.now(),
      workoutName: map['workoutName'] as String? ?? '',
      exercises: (map['exercises'] as List<dynamic>?)
          ?.map((e) => ExerciseLog.fromMap(e as Map<String, dynamic>))
          .toList() ??
          [],
      duration:
      Duration(minutes: (map['durationMinutes'] as num?)?.toInt() ?? 0),
      notes: map['notes'] as String?,
      isSynced: map['isSynced'] == 1,
      isDraft: map['isDraft'] == 1, // ⭐
    );
  }

  WorkoutSession copyWith({
    String? workoutName,
    List<ExerciseLog>? exercises,
    Duration? duration,
    String? notes,
    bool? isSynced,
    bool? isDraft, // ⭐
  }) {
    return WorkoutSession(
      id: id,
      userId: userId,
      date: date,
      workoutName: workoutName ?? this.workoutName,
      exercises: exercises ?? this.exercises,
      duration: duration ?? this.duration,
      notes: notes ?? this.notes,
      isSynced: isSynced ?? this.isSynced,
      isDraft: isDraft ?? this.isDraft, // ⭐
    );
  }
}