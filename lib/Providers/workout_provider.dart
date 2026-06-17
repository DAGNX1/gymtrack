import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../app/di/injection_container.dart';
import '../data/models/workout_session_model.dart';
import '../data/models/body_weight_model.dart';
import '../data/models/exercise_model.dart';
import '../data/services/database_service.dart';
import '../data/services/sync_service.dart';

class WorkoutProvider extends ChangeNotifier {
  final DatabaseService _dbService = sl<DatabaseService>();
  final SyncService _syncService = sl<SyncService>();
  static const _uuid = Uuid();

  List<WorkoutSession> _workouts = [];
  List<BodyWeight> _bodyWeights = [];
  bool _isLoading = false;

  List<WorkoutSession> get workouts => _workouts;
  List<BodyWeight> get bodyWeights => _bodyWeights;
  bool get isLoading => _isLoading;
  int get totalWorkouts => _workouts.length;

  int get thisWeekWorkouts {
    final now = DateTime.now();
    final daysSinceSaturday = (now.weekday % 7 + 1);
    final weekStart = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: daysSinceSaturday));
    return _workouts.where((w) => w.date.isAfter(weekStart)).length;
  }

  double? get latestBodyWeight =>
      _bodyWeights.isNotEmpty ? _bodyWeights.first.weight : null;

  Future<void> loadData(String userId) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _dbService.deleteOldDrafts(userId);
      _workouts = await _dbService.getLocalWorkouts(userId);
      _bodyWeights = await _dbService.getLocalBodyWeights(userId);
      debugPrint('📂 Loaded ${_workouts.length} workouts, ${_bodyWeights.length} weights');
    } catch (e) {
      debugPrint('❌ Error loading data: $e');
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<String> saveDraftWorkout({
    required String userId,
    required String workoutName,
    required List<ExerciseLog> exercises,
    required Duration duration,
  }) async {
    final today = DateTime.now();
    final draft = await _dbService.getDraftWorkout(
      userId: userId,
      workoutName: workoutName,
      date: today,
    );

    if (draft != null) {
      final updated = draft.copyWith(exercises: exercises, duration: duration);
      await _dbService.saveWorkoutLocally(updated);
      return draft.id;
    } else {
      final newDraft = WorkoutSession(
        id: _uuid.v4(),
        userId: userId,
        date: today,
        workoutName: workoutName,
        exercises: exercises,
        duration: duration,
        isSynced: false,
        isDraft: true,
      );
      await _dbService.saveWorkoutLocally(newDraft);
      return newDraft.id;
    }
  }

  Future<WorkoutSession?> getActiveDraft({
    required String userId,
    required String workoutName,
  }) async {
    return await _dbService.getDraftWorkout(
      userId: userId,
      workoutName: workoutName,
      date: DateTime.now(),
    );
  }

  Future<void> finalizeWorkout({
    required String workoutId,
    String? notes,
  }) async {
    try {
      await _dbService.finalizeDraftWorkout(workoutId);

      if (notes != null && notes.isNotEmpty) {
        final draft = _workouts.firstWhere(
              (w) => w.id == workoutId,
          orElse: () => WorkoutSession(
            id: workoutId,
            userId: '',
            date: DateTime.now(),
            workoutName: '',
            exercises: [],
            duration: Duration.zero,
          ),
        );
        if (draft.id.isNotEmpty) {
          final updated = draft.copyWith(notes: notes, isDraft: false);
          await _dbService.saveWorkoutLocally(updated);
        }
      }

      final userId = _workouts.isNotEmpty ? _workouts.first.userId : '';
      if (userId.isNotEmpty) {
        _workouts = await _dbService.getLocalWorkouts(userId);
        notifyListeners();
      }

      await _syncService.notifyDataChanged();
    } catch (e) {
      debugPrint('❌ Error finalizing workout: $e');
    }
  }

  Future<void> addWorkout({
    required String userId,
    required String workoutName,
    required List<ExerciseLog> exercises,
    required Duration duration,
    String? notes,
  }) async {
    final draftId = await saveDraftWorkout(
      userId: userId,
      workoutName: workoutName,
      exercises: exercises,
      duration: duration,
    );
    await finalizeWorkout(workoutId: draftId, notes: notes);
  }

  Future<void> deleteWorkout(String id) async {
    await _dbService.deleteWorkout(id);
    _workouts.removeWhere((w) => w.id == id);
    notifyListeners();
    await _syncService.notifyDataChanged();
  }

  Future<void> addBodyWeight({
    required String userId,
    required double weight,
    String? notes,
  }) async {
    final bodyWeight = BodyWeight(
      id: _uuid.v4(),
      userId: userId,
      weight: weight,
      date: DateTime.now(),
      notes: notes,
      isSynced: false,
    );
    await _dbService.saveBodyWeightLocally(bodyWeight);
    _bodyWeights.insert(0, bodyWeight);
    notifyListeners();
    await _syncService.notifyDataChanged();
  }

  Future<void> updateBodyWeight({
    required String id,
    required double newWeight,
    String? newNotes,
  }) async {
    final index = _bodyWeights.indexWhere((w) => w.id == id);
    if (index == -1) return;

    final updated = _bodyWeights[index].copyWith(
      weight: newWeight,
      notes: newNotes,
      isSynced: false,
    );
    await _dbService.saveBodyWeightLocally(updated);
    _bodyWeights[index] = updated;
    notifyListeners();
    await _syncService.notifyDataChanged();
  }

  Future<void> deleteBodyWeight(String id) async {
    await _dbService.deleteBodyWeight(id);
    _bodyWeights.removeWhere((w) => w.id == id);
    notifyListeners();
    await _syncService.notifyDataChanged();
  }

  void clear() {
    _workouts = [];
    _bodyWeights = [];
    _isLoading = false;
    notifyListeners();
  }
}