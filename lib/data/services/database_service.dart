import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/workout_session_model.dart';
import '../models/body_weight_model.dart';
import '../models/exercise_model.dart';
import '../models/workout_plan_model.dart';
import '../models/workout_template_model.dart';
import '../models/user_model.dart';
import '../models/custom_exercise_model.dart';

class DatabaseService {
  static Database? _database;
  static final DatabaseService _instance = DatabaseService._internal();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  factory DatabaseService() => _instance;
  DatabaseService._internal();

  // ⭐ Database version - زود الرقم ده لو ضفت column جديد
  static const int _dbVersion = 17;

  Future<Database> get database async {
    _database ??= await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final path = join(await getDatabasesPath(), 'gymtrack.db');
    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _createTables,
      onUpgrade: _onUpgrade,
      onOpen: _onDatabaseOpen,
    );
  }

  /// ⭐ يتنفذ كل ما الـ database يفتح - يتأكد إن كل الـ columns موجودة
  Future<void> _onDatabaseOpen(Database db) async {
    debugPrint('📂 Database opened, verifying schema...');
    await _ensureUserColumns(db);
  }

  /// ⭐ يتأكد إن كل الـ columns موجودة في جدول users
  Future<void> _ensureUserColumns(Database db) async {
    try {
      final tableInfo = await db.rawQuery("PRAGMA table_info(users)");
      final existingColumns =
      tableInfo.map((col) => col['name'] as String).toSet();

      // الأعمدة المطلوبة
      final requiredColumns = {
        'targetWeight': 'REAL',
      };

      for (final entry in requiredColumns.entries) {
        if (!existingColumns.contains(entry.key)) {
          try {
            await db.execute(
                'ALTER TABLE users ADD COLUMN ${entry.key} ${entry.value}');
            debugPrint('✅ Added missing column: ${entry.key}');
          } catch (e) {
            debugPrint('⚠️ Could not add ${entry.key}: $e');
          }
        }
      }
    } catch (e) {
      debugPrint('❌ Error verifying columns: $e');
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    debugPrint('🔄 Upgrading DB from $oldVersion to $newVersion');

    // ⭐ Version 17: Smart column verification
    if (oldVersion < 17) {
      await _ensureUserColumns(db);
    }

    // Version 16: targetWeight
    if (oldVersion < 16) {
      try {
        await db.execute('ALTER TABLE users ADD COLUMN targetWeight REAL');
        debugPrint('✅ Added targetWeight column');
      } catch (e) {
        debugPrint('⚠️ targetWeight: $e');
      }
    }

    // Version 15: day_plans isSynced
    if (oldVersion < 15) {
      try {
        await db.execute(
            'ALTER TABLE day_plans ADD COLUMN isSynced INTEGER DEFAULT 0');
      } catch (e) {
        debugPrint('⚠️ $e');
      }
    }

    // Version 14: custom_exercises isSynced
    if (oldVersion < 14) {
      try {
        await db.execute(
            'ALTER TABLE custom_exercises ADD COLUMN isSynced INTEGER DEFAULT 0');
      } catch (e) {
        debugPrint('⚠️ $e');
      }
    }

    // Version 13: workout_templates
    if (oldVersion < 13) {
      try {
        final tables = await db.rawQuery(
            "SELECT name FROM sqlite_master WHERE type='table' AND name='workout_templates'");
        if (tables.isEmpty) {
          await db.execute('''
            CREATE TABLE workout_templates (
              id TEXT PRIMARY KEY, userId TEXT NOT NULL, name TEXT NOT NULL,
              description TEXT, colorHex TEXT DEFAULT '#1E88E5',
              icon TEXT DEFAULT '💪', exercises TEXT NOT NULL,
              createdAt TEXT NOT NULL, updatedAt TEXT NOT NULL,
              lastUsedAt TEXT, timesUsed INTEGER DEFAULT 0,
              isSynced INTEGER DEFAULT 0
            )
          ''');
        } else {
          await db.execute(
              'ALTER TABLE workout_templates ADD COLUMN isSynced INTEGER DEFAULT 0');
        }
      } catch (e) {
        debugPrint('⚠️ $e');
      }
    }

    // Version 11: workouts isDraft
    if (oldVersion < 11) {
      try {
        await db.execute(
            'ALTER TABLE workouts ADD COLUMN isDraft INTEGER DEFAULT 0');
      } catch (e) {
        debugPrint('⚠️ $e');
      }
    }
  }

  Future<void> _createTables(Database db, int version) async {
    debugPrint('🆕 Creating tables for fresh install');

    // ⭐ Users table - مع كل الأعمدة المطلوبة
    await db.execute('''
      CREATE TABLE users (
        uid TEXT PRIMARY KEY,
        email TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        username TEXT NOT NULL,
        gender TEXT,
        birthday TEXT,
        initialWeight REAL,
        targetWeight REAL,
        height REAL,
        goal TEXT,
        weeklyTarget INTEGER,
        language TEXT DEFAULT 'arabic',
        profileImageUrl TEXT,
        localImagePath TEXT,
        updatedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE workouts (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        date TEXT NOT NULL,
        workoutName TEXT NOT NULL,
        exercises TEXT NOT NULL,
        durationMinutes INTEGER NOT NULL,
        notes TEXT,
        isSynced INTEGER DEFAULT 0,
        isDraft INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE body_weights (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        weight REAL NOT NULL,
        date TEXT NOT NULL,
        notes TEXT,
        isSynced INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE day_plans (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        dayOfWeek INTEGER NOT NULL,
        dayName TEXT NOT NULL,
        workoutName TEXT NOT NULL,
        isRestDay INTEGER DEFAULT 0,
        exercises TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        postponedToDay INTEGER,
        isSynced INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE workout_templates (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        name TEXT NOT NULL,
        description TEXT,
        colorHex TEXT DEFAULT '#1E88E5',
        icon TEXT DEFAULT '💪',
        exercises TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        lastUsedAt TEXT,
        timesUsed INTEGER DEFAULT 0,
        isSynced INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE custom_exercises (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        exerciseName TEXT NOT NULL,
        muscleGroup TEXT NOT NULL,
        notes TEXT,
        createdAt TEXT NOT NULL,
        isSynced INTEGER DEFAULT 0
      )
    ''');

    // Indexes
    await db.execute('CREATE INDEX idx_workouts_user ON workouts(userId)');
    await db.execute('CREATE INDEX idx_workouts_date ON workouts(date)');
    await db.execute('CREATE INDEX idx_workouts_draft ON workouts(isDraft)');
    await db.execute('CREATE INDEX idx_body_weights_user ON body_weights(userId)');
    await db.execute('CREATE INDEX idx_day_plans_user ON day_plans(userId)');
    await db.execute('CREATE INDEX idx_custom_exercises_user ON custom_exercises(userId)');
    await db.execute('CREATE INDEX idx_templates_user ON workout_templates(userId)');

    debugPrint('✅ All tables created successfully');
  }

  // ═══════════════════════ Users ═══════════════════════

  Future<void> saveUserLocally(UserModel user) async {
    try {
      final db = await database;
      final map = user.toMap();
      map['updatedAt'] = DateTime.now().toIso8601String();
      await db.insert('users', map, conflictAlgorithm: ConflictAlgorithm.replace);
      debugPrint('✅ User saved locally: ${user.uid}');
    } catch (e) {
      debugPrint('❌ Error saving user locally: $e');
      rethrow;
    }
  }

  Future<UserModel?> getLocalUser(String uid) async {
    try {
      final db = await database;
      final maps = await db.query('users',
          where: 'uid = ?', whereArgs: [uid], limit: 1);
      if (maps.isEmpty) return null;
      return UserModel.fromMap(maps.first);
    } catch (e) {
      debugPrint('❌ Error getting local user: $e');
      return null;
    }
  }

  Future<void> uploadUser(UserModel user) async {
    await _firestore
        .collection('users')
        .doc(user.uid)
        .set(user.toMap(), SetOptions(merge: true));
  }

  Future<UserModel?> fetchUserFromFirestore(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (!doc.exists || doc.data() == null) return null;
      return UserModel.fromMap(doc.data()!);
    } catch (e) {
      debugPrint('❌ Error fetching from Firestore: $e');
      return null;
    }
  }

  // ═══════════════════════ Templates ═══════════════════════

  Future<void> saveTemplate(WorkoutTemplate template) async {
    final db = await database;
    await db.insert('workout_templates', template.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<WorkoutTemplate>> getTemplates(String userId) async {
    final db = await database;
    final maps = await db.query('workout_templates',
        where: 'userId = ?',
        whereArgs: [userId],
        orderBy: 'createdAt DESC');
    return maps.map((map) => WorkoutTemplate.fromMap(map)).toList();
  }

  Future<List<WorkoutTemplate>> getUnsyncedTemplates(String userId) async {
    final db = await database;
    final maps = await db.query('workout_templates',
        where: 'userId = ? AND isSynced = 0', whereArgs: [userId]);
    return maps.map((map) => WorkoutTemplate.fromMap(map)).toList();
  }

  Future<void> markTemplateSynced(String id) async {
    final db = await database;
    await db.update('workout_templates', {'isSynced': 1},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<WorkoutTemplate?> getTemplate(String id) async {
    final db = await database;
    final maps = await db.query('workout_templates',
        where: 'id = ?', whereArgs: [id], limit: 1);
    if (maps.isEmpty) return null;
    return WorkoutTemplate.fromMap(maps.first);
  }

  Future<void> deleteTemplate(String id, String userId) async {
    final db = await database;
    await db.delete('workout_templates', where: 'id = ?', whereArgs: [id]);
    _tryDeleteFromFirestore('users/$userId/workoutTemplates/$id');
  }

  Future<void> uploadTemplate(WorkoutTemplate template) async {
    await _firestore
        .collection('users')
        .doc(template.userId)
        .collection('workoutTemplates')
        .doc(template.id)
        .set(template.toMap());
  }

  Future<void> downloadTemplates(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('workoutTemplates')
          .get();

      for (final doc in snapshot.docs) {
        try {
          final template = WorkoutTemplate.fromMap({
            ...doc.data(), 'id': doc.id, 'isSynced': 1,
          });
          await saveTemplate(template);
        } catch (e) {
          debugPrint('⚠️ Error parsing template: $e');
        }
      }
      debugPrint('✅ Downloaded ${snapshot.docs.length} templates');
    } catch (e) {
      debugPrint('❌ Error downloading templates: $e');
    }
  }

  // ═══════════════════════ Workouts ═══════════════════════

  Future<void> saveWorkoutLocally(WorkoutSession workout) async {
    final db = await database;
    await db.insert('workouts', {
      'id': workout.id,
      'userId': workout.userId,
      'date': workout.date.toIso8601String(),
      'workoutName': workout.workoutName,
      'exercises': jsonEncode(workout.exercises.map((e) => e.toMap()).toList()),
      'durationMinutes': workout.duration.inMinutes,
      'notes': workout.notes,
      'isSynced': workout.isSynced ? 1 : 0,
      'isDraft': workout.isDraft ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  WorkoutSession _parseWorkoutMap(Map<String, dynamic> map) {
    final exercisesList =
    jsonDecode(map['exercises'] as String) as List<dynamic>;
    return WorkoutSession(
      id: map['id'] as String,
      userId: map['userId'] as String,
      date: DateTime.parse(map['date'] as String),
      workoutName: map['workoutName'] as String,
      exercises: exercisesList
          .map((e) => ExerciseLog.fromMap(e as Map<String, dynamic>))
          .toList(),
      duration: Duration(minutes: map['durationMinutes'] as int),
      notes: map['notes'] as String?,
      isSynced: map['isSynced'] == 1,
      isDraft: (map['isDraft'] as int? ?? 0) == 1,
    );
  }

  Future<List<WorkoutSession>> getLocalWorkouts(String userId) async {
    final db = await database;
    final maps = await db.query('workouts',
        where: 'userId = ? AND isDraft = 0',
        whereArgs: [userId],
        orderBy: 'date DESC');
    return maps.map(_parseWorkoutMap).toList();
  }

  Future<WorkoutSession?> getDraftWorkout({
    required String userId,
    required String workoutName,
    required DateTime date,
  }) async {
    final db = await database;
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    final maps = await db.query('workouts',
        where: 'userId = ? AND workoutName = ? AND date >= ? AND date < ? AND isDraft = 1',
        whereArgs: [
          userId, workoutName,
          startOfDay.toIso8601String(),
          endOfDay.toIso8601String()
        ],
        limit: 1);
    if (maps.isEmpty) return null;
    return _parseWorkoutMap(maps.first);
  }

  Future<void> finalizeDraftWorkout(String workoutId) async {
    final db = await database;
    await db.update('workouts', {'isDraft': 0},
        where: 'id = ?', whereArgs: [workoutId]);
  }

  Future<void> deleteOldDrafts(String userId) async {
    final db = await database;
    final today = DateTime.now();
    final startOfToday = DateTime(today.year, today.month, today.day);
    await db.delete('workouts',
        where: 'userId = ? AND isDraft = 1 AND date < ?',
        whereArgs: [userId, startOfToday.toIso8601String()]);
  }

  Future<List<WorkoutSession>> getUnsyncedWorkouts(String userId) async {
    final db = await database;
    final maps = await db.query('workouts',
        where: 'userId = ? AND isSynced = 0 AND isDraft = 0',
        whereArgs: [userId]);
    return maps.map(_parseWorkoutMap).toList();
  }

  Future<void> markWorkoutSynced(String id) async {
    final db = await database;
    await db.update('workouts', {'isSynced': 1},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteWorkout(String id) async {
    final db = await database;
    final maps = await db.query('workouts', where: 'id = ?', whereArgs: [id]);
    String? userId;
    if (maps.isNotEmpty) userId = maps.first['userId'] as String;
    await db.delete('workouts', where: 'id = ?', whereArgs: [id]);
    if (userId != null) _tryDeleteFromFirestore('users/$userId/workouts/$id');
  }

  Future<void> uploadWorkout(WorkoutSession workout) async {
    if (workout.isDraft) return;
    await _firestore
        .collection('users')
        .doc(workout.userId)
        .collection('workouts')
        .doc(workout.id)
        .set(workout.toMap());
  }

  // ═══════════════════════ Body Weights ═══════════════════════

  Future<void> saveBodyWeightLocally(BodyWeight bodyWeight) async {
    final db = await database;
    await db.insert('body_weights', {
      'id': bodyWeight.id,
      'userId': bodyWeight.userId,
      'weight': bodyWeight.weight,
      'date': bodyWeight.date.toIso8601String(),
      'notes': bodyWeight.notes,
      'isSynced': bodyWeight.isSynced ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  BodyWeight _parseBodyWeightMap(Map<String, dynamic> map) {
    return BodyWeight(
      id: map['id'] as String,
      userId: map['userId'] as String,
      weight: (map['weight'] as num).toDouble(),
      date: DateTime.parse(map['date'] as String),
      notes: map['notes'] as String?,
      isSynced: map['isSynced'] == 1,
    );
  }

  Future<List<BodyWeight>> getLocalBodyWeights(String userId) async {
    final db = await database;
    final maps = await db.query('body_weights',
        where: 'userId = ?', whereArgs: [userId], orderBy: 'date DESC');
    return maps.map(_parseBodyWeightMap).toList();
  }

  Future<List<BodyWeight>> getUnsyncedBodyWeights(String userId) async {
    final db = await database;
    final maps = await db.query('body_weights',
        where: 'userId = ? AND isSynced = 0', whereArgs: [userId]);
    return maps.map(_parseBodyWeightMap).toList();
  }

  Future<void> markBodyWeightSynced(String id) async {
    final db = await database;
    await db.update('body_weights', {'isSynced': 1},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteBodyWeight(String id) async {
    final db = await database;
    final maps =
    await db.query('body_weights', where: 'id = ?', whereArgs: [id]);
    String? userId;
    if (maps.isNotEmpty) userId = maps.first['userId'] as String;
    await db.delete('body_weights', where: 'id = ?', whereArgs: [id]);
    if (userId != null) {
      _tryDeleteFromFirestore('users/$userId/bodyWeights/$id');
    }
  }

  Future<void> uploadBodyWeight(BodyWeight bodyWeight) async {
    await _firestore
        .collection('users')
        .doc(bodyWeight.userId)
        .collection('bodyWeights')
        .doc(bodyWeight.id)
        .set(bodyWeight.toMap());
  }

  // ═══════════════════════ Day Plans ═══════════════════════

  Future<void> saveDayPlan(String userId, DayPlan plan) async {
    final db = await database;
    await db.insert('day_plans', {
      'id': plan.id,
      'userId': userId,
      'dayOfWeek': plan.dayOfWeek,
      'dayName': plan.dayName,
      'workoutName': plan.workoutName,
      'isRestDay': plan.isRestDay ? 1 : 0,
      'exercises': jsonEncode(plan.exercises.map((e) => e.toMap()).toList()),
      'updatedAt': DateTime.now().toIso8601String(),
      'postponedToDay': plan.postponedToDay,
      'isSynced': plan.isSynced ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<DayPlan>> getWeeklyPlan(String userId) async {
    final db = await database;
    final maps = await db.query('day_plans',
        where: 'userId = ?', whereArgs: [userId], orderBy: 'dayOfWeek ASC');
    return maps.map((map) => DayPlan.fromMap(map)).toList();
  }

  Future<List<DayPlan>> getUnsyncedDayPlans(String userId) async {
    final db = await database;
    final maps = await db.query('day_plans',
        where: 'userId = ? AND isSynced = 0', whereArgs: [userId]);
    return maps.map((map) => DayPlan.fromMap(map)).toList();
  }

  Future<void> markDayPlanSynced(String id) async {
    final db = await database;
    await db.update('day_plans', {'isSynced': 1},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<void> uploadDayPlan(String userId, DayPlan plan) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('dayPlans')
        .doc(plan.id)
        .set(plan.toMap());
  }

  // ═══════════════════════ Custom Exercises ═══════════════════════

  Future<void> saveCustomExercise(CustomExercise exercise) async {
    final db = await database;
    await db.insert('custom_exercises', exercise.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<CustomExercise>> getCustomExercises(String userId) async {
    final db = await database;
    final maps = await db.query('custom_exercises',
        where: 'userId = ?', whereArgs: [userId], orderBy: 'createdAt DESC');
    return maps.map((map) => CustomExercise.fromMap(map)).toList();
  }

  Future<List<CustomExercise>> getUnsyncedCustomExercises(String userId) async {
    final db = await database;
    final maps = await db.query('custom_exercises',
        where: 'userId = ? AND isSynced = 0', whereArgs: [userId]);
    return maps.map((map) => CustomExercise.fromMap(map)).toList();
  }

  Future<void> markCustomExerciseSynced(String id) async {
    final db = await database;
    await db.update('custom_exercises', {'isSynced': 1},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteCustomExercise(String id, String userId) async {
    final db = await database;
    await db.delete('custom_exercises', where: 'id = ?', whereArgs: [id]);
    _tryDeleteFromFirestore('users/$userId/customExercises/$id');
  }

  Future<void> uploadCustomExercise(CustomExercise exercise) async {
    await _firestore
        .collection('users')
        .doc(exercise.userId)
        .collection('customExercises')
        .doc(exercise.id)
        .set(exercise.toMap());
  }

  // ═══════════════════════ Settings ═══════════════════════

  Future<String?> getSetting(String key) async {
    final db = await database;
    final result =
    await db.query('settings', where: 'key = ?', whereArgs: [key]);
    if (result.isEmpty) return null;
    return result.first['value'] as String;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert('settings', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ═══════════════════════ Clear All ═══════════════════════

  Future<void> clearUserData(String userId) async {
    final db = await database;
    await db.delete('users', where: 'uid = ?', whereArgs: [userId]);
    await db.delete('workouts', where: 'userId = ?', whereArgs: [userId]);
    await db.delete('body_weights', where: 'userId = ?', whereArgs: [userId]);
    await db.delete('day_plans', where: 'userId = ?', whereArgs: [userId]);
    await db.delete('custom_exercises',
        where: 'userId = ?', whereArgs: [userId]);
    await db.delete('workout_templates',
        where: 'userId = ?', whereArgs: [userId]);
  }

  Future<void> _tryDeleteFromFirestore(String path) async {
    try {
      await _firestore.doc(path).delete();
    } catch (_) {}
  }
}