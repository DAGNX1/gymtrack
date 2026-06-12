import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../data/models/workout_plan_model.dart';
import '../data/models/workout_session_model.dart';
import '../data/services/database_service.dart';

class PlanProvider extends ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();
  static const _uuid = Uuid();

  List<DayPlan> _weeklyPlan = [];
  bool _isLoading = false;
  bool _isSaving = false;

  List<DayPlan> get weeklyPlan => _weeklyPlan;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;

  // ترتيب الأيام: السبت → الجمعة
  static const List<int> daysOrder = [6, 7, 1, 2, 3, 4, 5];

  Future<void> loadWeeklyPlan(String userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      // ⭐ أولاً: نظف الأيام المكررة
      await _dbService.cleanupDuplicateDayPlans(userId);

      // ثانياً: حمل الأيام
      _weeklyPlan = await _dbService.getWeeklyPlan(userId);

      // ثالثاً: تأكد إن كل يوم موجود (السبت → الجمعة)
      // استخدم Set للتحقق السريع
      final existingDays = _weeklyPlan.map((p) => p.dayOfWeek).toSet();

      for (final day in daysOrder) {
        if (!existingDays.contains(day)) {
          // اليوم مش موجود → اعمله
          final restDay = DayPlan(
            id: _uuid.v4(),
            dayOfWeek: day,
            dayName: DayPlan.getDayName(day),
            workoutName: 'راحة',
            isRestDay: true,
            exercises: const [],
          );
          await _dbService.saveDayPlan(userId, restDay);
          _weeklyPlan.add(restDay);
        }
      }

      // رابعاً: رتب الأيام
      _sortPlan();
    } catch (e) {
      debugPrint('Error loading weekly plan: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  void _sortPlan() {
    _weeklyPlan.sort((a, b) {
      final indexA = daysOrder.indexOf(a.dayOfWeek);
      final indexB = daysOrder.indexOf(b.dayOfWeek);
      return indexA.compareTo(indexB);
    });
  }

  Future<void> saveDayPlan(String userId, DayPlan plan) async {
    _isSaving = true;
    notifyListeners();

    try {
      await _dbService.saveDayPlan(userId, plan);

      // ⭐ تحديث الـ list - بنحدث اللي عنده نفس dayOfWeek
      final index =
      _weeklyPlan.indexWhere((p) => p.dayOfWeek == plan.dayOfWeek);
      if (index >= 0) {
        _weeklyPlan[index] = plan;
      } else {
        _weeklyPlan.add(plan);
        _sortPlan();
      }
    } catch (e) {
      debugPrint('Error saving day plan: $e');
      rethrow;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> updateLastWeightsFromWorkouts(
      String userId,
      List<WorkoutSession> workouts,
      ) async {
    if (workouts.isEmpty) return;

    bool hasUpdates = false;

    for (int i = 0; i < _weeklyPlan.length; i++) {
      final dayPlan = _weeklyPlan[i];
      if (dayPlan.isRestDay || dayPlan.exercises.isEmpty) continue;

      bool dayUpdated = false;
      final updatedExercises = dayPlan.exercises.map((plannedEx) {
        for (final workout in workouts) {
          for (final exercise in workout.exercises) {
            if (exercise.exerciseName == plannedEx.exerciseName &&
                exercise.sets.isNotEmpty) {
              final lastSetsPerformance = exercise.sets
                  .map((s) => LastSetPerformance(
                setNumber: s.setNumber,
                weight: s.weight,
                reps: s.reps,
              ))
                  .toList();

              dayUpdated = true;
              return plannedEx.copyWith(
                lastWeight: exercise.maxWeight,
                lastReps: exercise.sets.first.reps,
                lastSetsPerformance: lastSetsPerformance,
              );
            }
          }
        }
        return plannedEx;
      }).toList();

      if (dayUpdated) {
        final updatedPlan =
        dayPlan.copyWith(exercises: updatedExercises);
        await _dbService.saveDayPlan(userId, updatedPlan);
        _weeklyPlan[i] = updatedPlan;
        hasUpdates = true;
      }
    }

    if (hasUpdates) notifyListeners();
  }

  DayPlan? getTodayOrPostponedWorkout(
      List<WorkoutSession> recentWorkouts) {
    if (_weeklyPlan.isEmpty) return null;

    final today = DateTime.now().weekday;

    // 1. تمرين متأجل لليوم
    for (final plan in _weeklyPlan) {
      if (plan.postponedToDay == today && !plan.isRestDay) {
        return plan;
      }
    }

    // 2. تمرين اليوم
    try {
      final todayPlan =
      _weeklyPlan.firstWhere((p) => p.dayOfWeek == today);

      if (todayPlan.postponedToDay != null &&
          todayPlan.postponedToDay != today) {
        return DayPlan(
          id: '',
          dayOfWeek: today,
          dayName: DayPlan.getDayName(today),
          workoutName: 'راحة',
          isRestDay: true,
          exercises: const [],
        );
      }

      return todayPlan;
    } catch (_) {
      return DayPlan(
        id: '',
        dayOfWeek: today,
        dayName: DayPlan.getDayName(today),
        workoutName: 'راحة',
        isRestDay: true,
        exercises: const [],
      );
    }
  }

  Future<void> postponeWorkout(
      String userId, DayPlan plan, int toDay) async {
    final updatedPlan = plan.copyWith(postponedToDay: toDay);
    await saveDayPlan(userId, updatedPlan);
  }

  Future<void> cancelPostponement(
      String userId, DayPlan plan) async {
    final updatedPlan = plan.copyWith(clearPostponement: true);
    await saveDayPlan(userId, updatedPlan);
  }
}