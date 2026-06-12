import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../data/models/custom_exercise_model.dart';
import '../data/services/database_service.dart';
import '../core/constants/app_constants.dart';

class CustomExercisesProvider extends ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const _uuid = Uuid();

  List<CustomExercise> _exercises = [];
  bool _isLoading = false;
  bool _isInitialized = false;

  List<CustomExercise> get exercises => _exercises;
  bool get isLoading => _isLoading;

  /// تجميع التمارين حسب العضلة
  Map<String, List<CustomExercise>> get exercisesByMuscle {
    final Map<String, List<CustomExercise>> grouped = {};
    for (final exercise in _exercises) {
      grouped.putIfAbsent(exercise.muscleGroup, () => []).add(exercise);
    }
    return grouped;
  }

  /// تحميل التمارين
  Future<void> loadExercises(String userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      // 1. حمل من Local
      final maps = await _dbService.getCustomExercises(userId);
      _exercises = maps.map((m) => CustomExercise.fromMap(m)).toList();

      // 2. مزامنة من Firestore
      await _syncFromFirestore(userId);

      // 3. ⭐ لو أول مرة (مفيش تمارين)، أضف الافتراضية
      if (_exercises.isEmpty && !_isInitialized) {
        await _initializeDefaultExercises(userId);
      }

      _isInitialized = true;
    } catch (e) {
      debugPrint('❌ Error loading exercises: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  /// ⭐ تهيئة التمارين الافتراضية (تتم مرة واحدة عند أول دخول)
  Future<void> _initializeDefaultExercises(String userId) async {
    debugPrint('🎯 Initializing default exercises for user: $userId');

    int count = 0;
    for (final muscle in AppConstants.exercisesByMuscle.keys) {
      final exercises = AppConstants.exercisesByMuscle[muscle]!;

      for (final exerciseName in exercises) {
        final exercise = CustomExercise(
          id: _uuid.v4(),
          userId: userId,
          exerciseName: exerciseName,
          muscleGroup: muscle,
          notes: null,
          createdAt: DateTime.now(),
        );

        // حفظ محلي
        await _dbService.saveCustomExercise(
          userId: userId,
          id: exercise.id,
          exerciseName: exercise.exerciseName,
          muscleGroup: exercise.muscleGroup,
          notes: exercise.notes,
        );

        _exercises.add(exercise);

        // رفع لـ Firestore
        await _uploadToFirestore(exercise);

        count++;
      }
    }

    debugPrint('✅ Initialized $count default exercises');
    notifyListeners();
  }

  /// إضافة تمرين جديد
  Future<bool> addExercise({
    required String userId,
    required String exerciseName,
    required String muscleGroup,
    String? notes,
  }) async {
    try {
      // تحقق من التكرار
      final exists = _exercises.any((e) =>
      e.exerciseName.trim().toLowerCase() ==
          exerciseName.trim().toLowerCase());

      if (exists) {
        debugPrint('❌ Exercise already exists');
        return false;
      }

      final exercise = CustomExercise(
        id: _uuid.v4(),
        userId: userId,
        exerciseName: exerciseName.trim(),
        muscleGroup: muscleGroup,
        notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
        createdAt: DateTime.now(),
      );

      await _dbService.saveCustomExercise(
        userId: userId,
        id: exercise.id,
        exerciseName: exercise.exerciseName,
        muscleGroup: exercise.muscleGroup,
        notes: exercise.notes,
      );

      _exercises.insert(0, exercise);
      notifyListeners();

      await _uploadToFirestore(exercise);

      return true;
    } catch (e) {
      debugPrint('❌ Error adding exercise: $e');
      return false;
    }
  }

  /// ⭐ تعديل اسم التمرين
  Future<bool> updateExerciseName({
    required String id,
    required String userId,
    required String newName,
  }) async {
    try {
      // تحقق من التكرار
      final exists = _exercises.any((e) =>
      e.id != id &&
          e.exerciseName.trim().toLowerCase() ==
              newName.trim().toLowerCase());

      if (exists) {
        debugPrint('❌ Exercise name already exists');
        return false;
      }

      final index = _exercises.indexWhere((e) => e.id == id);
      if (index == -1) return false;

      final updated = _exercises[index].copyWith(
        exerciseName: newName.trim(),
      );

      // حفظ محلي (نمسح القديم ونضيف الجديد)
      await _dbService.saveCustomExercise(
        userId: userId,
        id: updated.id,
        exerciseName: updated.exerciseName,
        muscleGroup: updated.muscleGroup,
        notes: updated.notes,
      );

      _exercises[index] = updated;
      notifyListeners();

      await _uploadToFirestore(updated);

      return true;
    } catch (e) {
      debugPrint('❌ Error updating exercise name: $e');
      return false;
    }
  }

  /// ⭐ تعديل العضلة المستهدفة
  Future<bool> updateExerciseMuscle({
    required String id,
    required String userId,
    required String newMuscle,
  }) async {
    try {
      final index = _exercises.indexWhere((e) => e.id == id);
      if (index == -1) return false;

      final updated = _exercises[index].copyWith(
        muscleGroup: newMuscle,
      );

      await _dbService.saveCustomExercise(
        userId: userId,
        id: updated.id,
        exerciseName: updated.exerciseName,
        muscleGroup: updated.muscleGroup,
        notes: updated.notes,
      );

      _exercises[index] = updated;
      notifyListeners();

      await _uploadToFirestore(updated);

      return true;
    } catch (e) {
      debugPrint('❌ Error updating muscle: $e');
      return false;
    }
  }

  /// تحديث ملاحظات التمرين
  Future<void> updateNotes({
    required String id,
    required String userId,
    String? notes,
  }) async {
    try {
      await _dbService.updateCustomExerciseNotes(
        id: id,
        notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
      );

      final index = _exercises.indexWhere((e) => e.id == id);
      if (index != -1) {
        _exercises[index] = _exercises[index].copyWith(notes: notes);
        notifyListeners();

        await _uploadToFirestore(_exercises[index]);
      }
    } catch (e) {
      debugPrint('❌ Error updating notes: $e');
    }
  }

  /// حذف تمرين
  Future<void> deleteExercise(String id, String userId) async {
    try {
      await _dbService.deleteCustomExercise(id);
      _exercises.removeWhere((e) => e.id == id);
      notifyListeners();

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('customExercises')
          .doc(id)
          .delete();
    } catch (e) {
      debugPrint('❌ Error deleting exercise: $e');
    }
  }

  /// الحصول على ملاحظات تمرين معين
  String? getNotesByName(String exerciseName) {
    try {
      final exercise = _exercises.firstWhere(
            (e) =>
        e.exerciseName.trim().toLowerCase() ==
            exerciseName.trim().toLowerCase(),
      );
      return exercise.notes;
    } catch (_) {
      return null;
    }
  }

  /// رفع تمرين لـ Firestore
  Future<void> _uploadToFirestore(CustomExercise exercise) async {
    try {
      await _firestore
          .collection('users')
          .doc(exercise.userId)
          .collection('customExercises')
          .doc(exercise.id)
          .set(exercise.toMap());
    } catch (e) {
      debugPrint('❌ Error uploading to Firestore: $e');
    }
  }

  /// مزامنة من Firestore
  Future<void> _syncFromFirestore(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('customExercises')
          .get();

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final exercise = CustomExercise.fromMap(data);

        if (!_exercises.any((e) => e.id == exercise.id)) {
          await _dbService.saveCustomExercise(
            userId: exercise.userId,
            id: exercise.id,
            exerciseName: exercise.exerciseName,
            muscleGroup: exercise.muscleGroup,
            notes: exercise.notes,
          );
          _exercises.add(exercise);
        }
      }

      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error syncing from Firestore: $e');
    }
  }
}