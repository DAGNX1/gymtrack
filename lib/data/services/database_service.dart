import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/workout_session_model.dart';
import '../models/body_weight_model.dart';
import '../models/exercise_model.dart';
import '../models/workout_plan_model.dart';
import '../models/user_model.dart';

class DatabaseService {
  static Database? _database;
  static final DatabaseService _instance = DatabaseService._internal();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Future<Database> get database async {
    _database ??= await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final path = join(await getDatabasesPath(), 'gymtrack.db');
    return await openDatabase(
      path,
      version: 11, // ⭐ Version 11 (إضافة isDraft)
      onCreate: _createTables,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(
      Database db, int oldVersion, int newVersion) async {
    debugPrint('🔄 Upgrading DB from $oldVersion to $newVersion');

    // ⭐ Migration للـ version 10 - users table
    if (oldVersion < 10) {
      try {
        await db.execute('DROP TABLE IF EXISTS users');

        await db.execute('''
          CREATE TABLE users (
            uid TEXT PRIMARY KEY,
            email TEXT NOT NULL,
            createdAt TEXT NOT NULL,
            username TEXT NOT NULL,
            gender TEXT,
            birthday TEXT,
            initialWeight REAL,
            height REAL,
            goal TEXT,
            weeklyTarget INTEGER,
            language TEXT DEFAULT 'arabic',
            profileImageUrl TEXT,
            localImagePath TEXT,
            updatedAt TEXT NOT NULL
          )
        ''');

        debugPrint('✅ Users table recreated with localImagePath');
      } catch (e) {
        debugPrint('❌ Error upgrading users table: $e');
      }
    }

    // ⭐ Migration للـ version 11 - إضافة isDraft للـ workouts
    if (oldVersion < 11) {
      try {
        await db.execute(
          'ALTER TABLE workouts ADD COLUMN isDraft INTEGER DEFAULT 0',
        );
        debugPrint('✅ Added isDraft column to workouts');
      } catch (e) {
        debugPrint('⚠️ Error adding isDraft column: $e');
      }
    }

    // باقي الـ migrations القديمة (للأمان)
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS day_plans (
          id TEXT PRIMARY KEY,
          userId TEXT NOT NULL,
          dayOfWeek INTEGER NOT NULL,
          dayName TEXT NOT NULL,
          workoutName TEXT NOT NULL,
          isRestDay INTEGER DEFAULT 0,
          exercises TEXT NOT NULL,
          updatedAt TEXT NOT NULL
        )
      ''');
    }
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS settings (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''');
    }
    if (oldVersion < 4) {
      try {
        await db.execute(
          'ALTER TABLE day_plans ADD COLUMN postponedToDay INTEGER',
        );
      } catch (_) {}
    }
    if (oldVersion < 5) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS custom_exercises (
          id TEXT PRIMARY KEY,
          userId TEXT NOT NULL,
          exerciseName TEXT NOT NULL,
          muscleGroup TEXT NOT NULL,
          notes TEXT,
          createdAt TEXT NOT NULL
        )
      ''');
    }
  }

  Future<void> _createTables(Database db, int version) async {
    // ═══════════════ Users Table ═══════════════
    await db.execute('''
      CREATE TABLE users (
        uid TEXT PRIMARY KEY,
        email TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        username TEXT NOT NULL,
        gender TEXT,
        birthday TEXT,
        initialWeight REAL,
        height REAL,
        goal TEXT,
        weeklyTarget INTEGER,
        language TEXT DEFAULT 'arabic',
        profileImageUrl TEXT,
        localImagePath TEXT,
        updatedAt TEXT NOT NULL
      )
    ''');

    // ═══════════════ Workouts Table ═══════════════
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

    // ═══════════════ Body Weights Table ═══════════════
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

    // ═══════════════ Day Plans Table ═══════════════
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
        postponedToDay INTEGER
      )
    ''');

    // ═══════════════ Settings Table ═══════════════
    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    // ═══════════════ Custom Exercises Table ═══════════════
    await db.execute('''
      CREATE TABLE custom_exercises (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        exerciseName TEXT NOT NULL,
        muscleGroup TEXT NOT NULL,
        notes TEXT,
        createdAt TEXT NOT NULL
      )
    ''');

    // ═══════════════ Indexes ═══════════════
    await db.execute(
        'CREATE INDEX idx_workouts_user ON workouts(userId)');
    await db.execute(
        'CREATE INDEX idx_workouts_date ON workouts(date)');
    await db.execute(
        'CREATE INDEX idx_workouts_draft ON workouts(isDraft)'); // ⭐
    await db.execute(
        'CREATE INDEX idx_body_weights_user ON body_weights(userId)');
    await db.execute(
        'CREATE INDEX idx_day_plans_user ON day_plans(userId)');
    await db.execute(
        'CREATE INDEX idx_custom_exercises_user ON custom_exercises(userId)');
  }

  // ═══════════════════════ Users ═══════════════════════

  Future<void> saveUserLocally(UserModel user) async {
    final db = await database;
    final map = user.toMap();
    map['updatedAt'] = DateTime.now().toIso8601String();

    await db.insert(
      'users',
      map,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<UserModel?> getLocalUser(String uid) async {
    final db = await database;
    final maps = await db.query(
      'users',
      where: 'uid = ?',
      whereArgs: [uid],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return UserModel.fromMap(maps.first);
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
      return null;
    }
  }

  Future<void> deleteLocalUser(String uid) async {
    final db = await database;
    await db.delete('users', where: 'uid = ?', whereArgs: [uid]);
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
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ═══════════════════════ Workouts ═══════════════════════

  Future<void> saveWorkoutLocally(WorkoutSession workout) async {
    final db = await database;
    await db.insert(
      'workouts',
      {
        'id': workout.id,
        'userId': workout.userId,
        'date': workout.date.toIso8601String(),
        'workoutName': workout.workoutName,
        'exercises': jsonEncode(
          workout.exercises.map((e) => e.toMap()).toList(),
        ),
        'durationMinutes': workout.duration.inMinutes,
        'notes': workout.notes,
        'isSynced': workout.isSynced ? 1 : 0,
        'isDraft': workout.isDraft ? 1 : 0, // ⭐
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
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
      isDraft: (map['isDraft'] as int? ?? 0) == 1, // ⭐
    );
  }

  /// جلب التمارين النهائية فقط (مش الـ Drafts)
  Future<List<WorkoutSession>> getLocalWorkouts(String userId) async {
    final db = await database;
    final maps = await db.query(
      'workouts',
      where: 'userId = ? AND isDraft = 0', // ⭐ فقط النهائية
      whereArgs: [userId],
      orderBy: 'date DESC',
    );
    return maps.map(_parseWorkoutMap).toList();
  }

  /// ⭐ جلب التمرين الـ Draft (لو موجود)
  Future<WorkoutSession?> getDraftWorkout({
    required String userId,
    required String workoutName,
    required DateTime date,
  }) async {
    final db = await database;

    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final maps = await db.query(
      'workouts',
      where:
      'userId = ? AND workoutName = ? AND date >= ? AND date < ? AND isDraft = 1',
      whereArgs: [
        userId,
        workoutName,
        startOfDay.toIso8601String(),
        endOfDay.toIso8601String(),
      ],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return _parseWorkoutMap(maps.first);
  }

  /// ⭐ تحديث الـ Draft
  Future<void> updateDraftWorkout(WorkoutSession workout) async {
    await saveWorkoutLocally(workout);
  }

  /// ⭐ تحويل الـ Draft لتمرين نهائي
  Future<void> finalizeDraftWorkout(String workoutId) async {
    final db = await database;
    await db.update(
      'workouts',
      {'isDraft': 0},
      where: 'id = ?',
      whereArgs: [workoutId],
    );
  }

  /// ⭐ جلب كل الـ Drafts للمستخدم (للتنظيف لو محتاج)
  Future<List<WorkoutSession>> getAllDrafts(String userId) async {
    final db = await database;
    final maps = await db.query(
      'workouts',
      where: 'userId = ? AND isDraft = 1',
      whereArgs: [userId],
      orderBy: 'date DESC',
    );
    return maps.map(_parseWorkoutMap).toList();
  }

  /// ⭐ حذف Draft قديم (مثلاً لو تركها من يوم سابق)
  Future<void> deleteOldDrafts(String userId) async {
    final db = await database;
    final today = DateTime.now();
    final startOfToday = DateTime(today.year, today.month, today.day);

    await db.delete(
      'workouts',
      where: 'userId = ? AND isDraft = 1 AND date < ?',
      whereArgs: [userId, startOfToday.toIso8601String()],
    );

    debugPrint('🧹 Cleaned up old drafts');
  }

  Future<List<WorkoutSession>> getUnsyncedWorkouts(String userId) async {
    final db = await database;
    final maps = await db.query(
      'workouts',
      where: 'userId = ? AND isSynced = 0 AND isDraft = 0', // ⭐ فقط النهائية
      whereArgs: [userId],
    );
    return maps.map(_parseWorkoutMap).toList();
  }

  Future<void> markWorkoutSynced(String id) async {
    final db = await database;
    await db.update(
      'workouts',
      {'isSynced': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteWorkout(String id) async {
    final db = await database;
    final maps =
    await db.query('workouts', where: 'id = ?', whereArgs: [id]);
    String? userId;
    if (maps.isNotEmpty) {
      userId = maps.first['userId'] as String;
    }

    await db.delete('workouts', where: 'id = ?', whereArgs: [id]);

    if (userId != null) {
      _tryDeleteFromFirestore('users/$userId/workouts/$id');
    }
  }

  // ═══════════════════════ Body Weights ═══════════════════════

  Future<void> saveBodyWeightLocally(BodyWeight bodyWeight) async {
    final db = await database;
    await db.insert(
      'body_weights',
      {
        'id': bodyWeight.id,
        'userId': bodyWeight.userId,
        'weight': bodyWeight.weight,
        'date': bodyWeight.date.toIso8601String(),
        'notes': bodyWeight.notes,
        'isSynced': bodyWeight.isSynced ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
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
    final maps = await db.query(
      'body_weights',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'date DESC',
    );
    return maps.map(_parseBodyWeightMap).toList();
  }

  Future<List<BodyWeight>> getUnsyncedBodyWeights(String userId) async {
    final db = await database;
    final maps = await db.query(
      'body_weights',
      where: 'userId = ? AND isSynced = 0',
      whereArgs: [userId],
    );
    return maps.map(_parseBodyWeightMap).toList();
  }

  Future<void> markBodyWeightSynced(String id) async {
    final db = await database;
    await db.update(
      'body_weights',
      {'isSynced': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteBodyWeight(String id) async {
    final db = await database;
    final maps =
    await db.query('body_weights', where: 'id = ?', whereArgs: [id]);
    String? userId;
    if (maps.isNotEmpty) {
      userId = maps.first['userId'] as String;
    }

    await db.delete('body_weights', where: 'id = ?', whereArgs: [id]);

    if (userId != null) {
      _tryDeleteFromFirestore('users/$userId/bodyWeights/$id');
    }
  }

  // ═══════════════════════ Day Plans ═══════════════════════

  Future<void> saveDayPlan(String userId, DayPlan plan) async {
    final db = await database;
    await db.insert(
      'day_plans',
      {
        'id': plan.id,
        'userId': userId,
        'dayOfWeek': plan.dayOfWeek,
        'dayName': plan.dayName,
        'workoutName': plan.workoutName,
        'isRestDay': plan.isRestDay ? 1 : 0,
        'exercises':
        jsonEncode(plan.exercises.map((e) => e.toMap()).toList()),
        'updatedAt': DateTime.now().toIso8601String(),
        'postponedToDay': plan.postponedToDay,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<DayPlan>> getWeeklyPlan(String userId) async {
    final db = await database;
    final maps = await db.query(
      'day_plans',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'dayOfWeek ASC',
    );
    return maps.map((map) => DayPlan.fromMap(map)).toList();
  }

  Future<void> cleanupDuplicateDayPlans(String userId) async {
    final db = await database;

    final allPlans = await db.query(
      'day_plans',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'updatedAt DESC',
    );

    final Map<int, List<Map<String, dynamic>>> grouped = {};
    for (final plan in allPlans) {
      final dayOfWeek = plan['dayOfWeek'] as int;
      grouped.putIfAbsent(dayOfWeek, () => []).add(plan);
    }

    for (final entry in grouped.entries) {
      if (entry.value.length > 1) {
        for (int i = 1; i < entry.value.length; i++) {
          final idToDelete = entry.value[i]['id'] as String;
          await db.delete(
            'day_plans',
            where: 'id = ?',
            whereArgs: [idToDelete],
          );
        }
      }
    }
  }

  // ═══════════════════════ Custom Exercises ═══════════════════════

  Future<void> saveCustomExercise({
    required String userId,
    required String id,
    required String exerciseName,
    required String muscleGroup,
    String? notes,
  }) async {
    final db = await database;
    await db.insert(
      'custom_exercises',
      {
        'id': id,
        'userId': userId,
        'exerciseName': exerciseName,
        'muscleGroup': muscleGroup,
        'notes': notes,
        'createdAt': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getCustomExercises(
      String userId) async {
    final db = await database;
    return await db.query(
      'custom_exercises',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'createdAt DESC',
    );
  }

  Future<void> deleteCustomExercise(String id) async {
    final db = await database;
    await db.delete(
      'custom_exercises',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updateCustomExerciseNotes({
    required String id,
    String? notes,
  }) async {
    final db = await database;
    await db.update(
      'custom_exercises',
      {'notes': notes},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ═══════════════════════ Firebase Upload ═══════════════════════

  Future<void> uploadWorkout(WorkoutSession workout) async {
    // ⭐ ما نرفعش الـ Drafts
    if (workout.isDraft) return;

    await _firestore
        .collection('users')
        .doc(workout.userId)
        .collection('workouts')
        .doc(workout.id)
        .set(workout.toMap());
  }

  Future<void> uploadBodyWeight(BodyWeight bodyWeight) async {
    await _firestore
        .collection('users')
        .doc(bodyWeight.userId)
        .collection('bodyWeights')
        .doc(bodyWeight.id)
        .set(bodyWeight.toMap());
  }

  Future<void> uploadDayPlan(String userId, DayPlan plan) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('dayPlans')
        .doc(plan.id)
        .set(plan.toMap());
  }

  Future<void> _tryDeleteFromFirestore(String path) async {
    try {
      await _firestore.doc(path).delete();
    } catch (_) {}
  }

  // ═══════════════════════ Clear All ═══════════════════════

  Future<void> clearUserData(String userId) async {
    final db = await database;
    await db.delete('users', where: 'uid = ?', whereArgs: [userId]);
    await db.delete('workouts', where: 'userId = ?', whereArgs: [userId]);
    await db.delete('body_weights',
        where: 'userId = ?', whereArgs: [userId]);
    await db.delete('day_plans', where: 'userId = ?', whereArgs: [userId]);
    await db.delete('custom_exercises',
        where: 'userId = ?', whereArgs: [userId]);
  }
}