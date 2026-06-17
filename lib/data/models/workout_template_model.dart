import 'dart:convert';

// ⭐ Model موحد للـ Set Performance
class LastSetPerformance {
  final int setNumber;
  final double weight;
  final int reps;

  const LastSetPerformance({
    required this.setNumber,
    required this.weight,
    required this.reps,
  });

  Map<String, dynamic> toMap() => {
    'setNumber': setNumber,
    'weight': weight,
    'reps': reps,
  };

  factory LastSetPerformance.fromMap(Map<String, dynamic> map) {
    return LastSetPerformance(
      setNumber: (map['setNumber'] as num?)?.toInt() ?? 1,
      weight: (map['weight'] as num?)?.toDouble() ?? 0,
      reps: (map['reps'] as num?)?.toInt() ?? 0,
    );
  }
}

// ⭐ Model موحد للتمرين (بدل TemplateExercise و PlannedExercise)
class TemplateExercise {
  final String id;
  final String exerciseName;
  final String muscleGroup;
  final int targetSets;
  final double targetWeight;
  final int targetReps;
  final double? lastWeight;
  final int? lastReps;
  final List<LastSetPerformance>? lastSetsPerformance;

  const TemplateExercise({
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

  Map<String, dynamic> toMap() => {
    'id': id,
    'exerciseName': exerciseName,
    'muscleGroup': muscleGroup,
    'targetSets': targetSets,
    'targetWeight': targetWeight,
    'targetReps': targetReps,
    'lastWeight': lastWeight,
    'lastReps': lastReps,
    'lastSetsPerformance': lastSetsPerformance?.map((s) => s.toMap()).toList(),
  };

  factory TemplateExercise.fromMap(Map<String, dynamic> map) {
    List<LastSetPerformance>? lastSets;
    final rawLastSets = map['lastSetsPerformance'];
    if (rawLastSets != null && rawLastSets is List) {
      lastSets = rawLastSets
          .map((s) => LastSetPerformance.fromMap(s as Map<String, dynamic>))
          .toList();
    }

    return TemplateExercise(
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

  TemplateExercise copyWith({
    String? exerciseName,
    String? muscleGroup,
    int? targetSets,
    double? targetWeight,
    int? targetReps,
    double? lastWeight,
    int? lastReps,
    List<LastSetPerformance>? lastSetsPerformance,
  }) {
    return TemplateExercise(
      id: id,
      exerciseName: exerciseName ?? this.exerciseName,
      muscleGroup: muscleGroup ?? this.muscleGroup,
      targetSets: targetSets ?? this.targetSets,
      targetWeight: targetWeight ?? this.targetWeight,
      targetReps: targetReps ?? this.targetReps,
      lastWeight: lastWeight ?? this.lastWeight,
      lastReps: lastReps ?? this.lastReps,
      lastSetsPerformance: lastSetsPerformance ?? this.lastSetsPerformance,
    );
  }
}

class WorkoutTemplate {
  final String id;
  final String userId;
  final String name;
  final String? description;
  final String colorHex;
  final String icon;
  final List<TemplateExercise> exercises;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? lastUsedAt;
  final int timesUsed;
  final bool isSynced;

  const WorkoutTemplate({
    required this.id,
    required this.userId,
    required this.name,
    this.description,
    this.colorHex = '#1E88E5',
    this.icon = '💪',
    required this.exercises,
    required this.createdAt,
    required this.updatedAt,
    this.lastUsedAt,
    this.timesUsed = 0,
    this.isSynced = false,
  });

  int get totalSets => exercises.fold<int>(0, (sum, e) => sum + e.targetSets);
  int get exerciseCount => exercises.length;

  int? get daysSinceLastUse {
    if (lastUsedAt == null) return null;
    return DateTime.now().difference(lastUsedAt!).inDays;
  }

  String get lastUsedText {
    if (lastUsedAt == null) return 'لم تستخدمه بعد';
    final days = daysSinceLastUse!;
    if (days == 0) return 'النهاردة';
    if (days == 1) return 'أمس';
    if (days < 7) return 'من $days أيام';
    if (days < 14) return 'من أسبوع';
    if (days < 30) return 'من ${(days / 7).floor()} أسابيع';
    if (days < 60) return 'من شهر';
    return 'من ${(days / 30).floor()} شهور';
  }

  bool get isOverdue => daysSinceLastUse != null && daysSinceLastUse! > 7;

  Map<String, dynamic> toMap() => {
    'id': id,
    'userId': userId,
    'name': name,
    'description': description,
    'colorHex': colorHex,
    'icon': icon,
    'exercises': jsonEncode(exercises.map((e) => e.toMap()).toList()),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'lastUsedAt': lastUsedAt?.toIso8601String(),
    'timesUsed': timesUsed,
    'isSynced': isSynced ? 1 : 0,
  };

  factory WorkoutTemplate.fromMap(Map<String, dynamic> map) {
    List<dynamic> exercisesList;
    final rawExercises = map['exercises'];
    if (rawExercises is String) {
      exercisesList = jsonDecode(rawExercises) as List<dynamic>;
    } else if (rawExercises is List) {
      exercisesList = rawExercises;
    } else {
      exercisesList = [];
    }

    return WorkoutTemplate(
      id: map['id'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      description: map['description'] as String?,
      colorHex: map['colorHex'] as String? ?? '#1E88E5',
      icon: map['icon'] as String? ?? '💪',
      exercises: exercisesList
          .map((e) => TemplateExercise.fromMap(e as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(map['updatedAt'] as String? ?? '') ?? DateTime.now(),
      lastUsedAt: map['lastUsedAt'] != null
          ? DateTime.tryParse(map['lastUsedAt'] as String)
          : null,
      timesUsed: (map['timesUsed'] as num?)?.toInt() ?? 0,
      isSynced: map['isSynced'] == 1,
    );
  }

  WorkoutTemplate copyWith({
    String? name,
    String? description,
    String? colorHex,
    String? icon,
    List<TemplateExercise>? exercises,
    DateTime? lastUsedAt,
    int? timesUsed,
    bool? isSynced,
    bool clearLastUsed = false,
  }) {
    return WorkoutTemplate(
      id: id,
      userId: userId,
      name: name ?? this.name,
      description: description ?? this.description,
      colorHex: colorHex ?? this.colorHex,
      icon: icon ?? this.icon,
      exercises: exercises ?? this.exercises,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      lastUsedAt: clearLastUsed ? null : (lastUsedAt ?? this.lastUsedAt),
      timesUsed: timesUsed ?? this.timesUsed,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}

// ألوان وأيقونات متاحة
class TemplateColors {
  static const List<TemplateColorOption> available = [
    TemplateColorOption(name: 'أزرق', hex: '#1E88E5'),
    TemplateColorOption(name: 'أخضر', hex: '#00C853'),
    TemplateColorOption(name: 'برتقالي', hex: '#FF6D00'),
    TemplateColorOption(name: 'أحمر', hex: '#FF5252'),
    TemplateColorOption(name: 'بنفسجي', hex: '#7C4DFF'),
    TemplateColorOption(name: 'وردي', hex: '#EC407A'),
    TemplateColorOption(name: 'تركواز', hex: '#00BFA5'),
    TemplateColorOption(name: 'كهرماني', hex: '#FFB300'),
  ];
}

class TemplateColorOption {
  final String name;
  final String hex;
  const TemplateColorOption({required this.name, required this.hex});
}

class TemplateIcons {
  static const List<String> available = [
    '💪', '🏋️', '🔥', '⚡', '🎯', '🚀',
    '👊', '💯', '🦾', '🏃', '🤸', '🧘',
    '⚔️', '🛡️', '👑', '⭐',
  ];
}