import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../app/di/injection_container.dart';
import '../data/models/custom_exercise_model.dart';
import '../data/services/database_service.dart';
import '../data/services/sync_service.dart';

class CustomExercisesProvider extends ChangeNotifier {
  final DatabaseService _dbService = sl<DatabaseService>();
  final SyncService _syncService = sl<SyncService>();
  static const _uuid = Uuid();

  List<CustomExercise> _exercises = [];
  bool _isLoading = false;

  List<CustomExercise> get exercises => _exercises;
  bool get isLoading => _isLoading;
  bool get isEmpty => _exercises.isEmpty;
  int get count => _exercises.length;

  Map<String, List<CustomExercise>> get exercisesByMuscle {
    final Map<String, List<CustomExercise>> grouped = {};
    for (final exercise in _exercises) {
      grouped.putIfAbsent(exercise.muscleGroup, () => []).add(exercise);
    }
    return grouped;
  }

  Future<void> loadExercises(String userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _exercises = await _dbService.getCustomExercises(userId);
      debugPrint('📂 Loaded ${_exercises.length} exercises');
    } catch (e) {
      debugPrint('❌ Error loading exercises: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> addExercise({
    required String userId,
    required String exerciseName,
    required String muscleGroup,
    String? notes,
  }) async {
    try {
      final exists = _exercises.any((e) =>
      e.exerciseName.trim().toLowerCase() ==
          exerciseName.trim().toLowerCase());

      if (exists) return false;

      final exercise = CustomExercise(
        id: _uuid.v4(),
        userId: userId,
        exerciseName: exerciseName.trim(),
        muscleGroup: muscleGroup,
        notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
        createdAt: DateTime.now(),
        isSynced: false,
      );

      await _dbService.saveCustomExercise(exercise);
      _exercises.insert(0, exercise);
      notifyListeners();

      await _syncService.notifyDataChanged();
      debugPrint('✅ Exercise added: ${exercise.exerciseName}');
      return true;
    } catch (e) {
      debugPrint('❌ Error adding exercise: $e');
      return false;
    }
  }

  Future<bool> updateExerciseName({
    required String id,
    required String userId,
    required String newName,
  }) async {
    try {
      final exists = _exercises.any((e) =>
      e.id != id &&
          e.exerciseName.trim().toLowerCase() ==
              newName.trim().toLowerCase());

      if (exists) return false;

      final index = _exercises.indexWhere((e) => e.id == id);
      if (index == -1) return false;

      final updated = _exercises[index].copyWith(
        exerciseName: newName.trim(),
        isSynced: false,
      );

      await _dbService.saveCustomExercise(updated);
      _exercises[index] = updated;
      notifyListeners();

      await _syncService.notifyDataChanged();
      return true;
    } catch (e) {
      debugPrint('❌ Error updating exercise: $e');
      return false;
    }
  }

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
        isSynced: false,
      );

      await _dbService.saveCustomExercise(updated);
      _exercises[index] = updated;
      notifyListeners();

      await _syncService.notifyDataChanged();
      return true;
    } catch (e) {
      debugPrint('❌ Error updating muscle: $e');
      return false;
    }
  }

  Future<void> updateNotes({
    required String id,
    required String userId,
    String? notes,
  }) async {
    try {
      final index = _exercises.indexWhere((e) => e.id == id);
      if (index == -1) return;

      final updated = _exercises[index].copyWith(
        notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
        isSynced: false,
      );

      await _dbService.saveCustomExercise(updated);
      _exercises[index] = updated;
      notifyListeners();

      await _syncService.notifyDataChanged();
    } catch (e) {
      debugPrint('❌ Error updating notes: $e');
    }
  }

  Future<void> deleteExercise(String id, String userId) async {
    try {
      await _dbService.deleteCustomExercise(id, userId);
      _exercises.removeWhere((e) => e.id == id);
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error deleting exercise: $e');
    }
  }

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

  void clear() {
    _exercises = [];
    _isLoading = false;
    notifyListeners();
  }
}