import '../models/workout_session_model.dart';
import '../models/body_weight_model.dart';
import '../models/user_model.dart';

class StatisticsService {
  const StatisticsService();

  // ═══════════════════════ Overview ═══════════════════════

  OverviewStats calculateOverview(List<WorkoutSession> workouts) {
    if (workouts.isEmpty) return OverviewStats.empty();

    final now = DateTime.now();
    final daysSinceSaturday = (now.weekday % 7 + 1);
    final weekStart = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: daysSinceSaturday));
    final monthStart = DateTime(now.year, now.month, 1);

    final thisWeekWorkouts =
        workouts.where((w) => w.date.isAfter(weekStart)).length;
    final thisMonthWorkouts =
        workouts.where((w) => w.date.isAfter(monthStart)).length;
    final totalSets = workouts.fold<int>(0, (sum, w) => sum + w.totalSets);
    final totalVolume =
    workouts.fold<double>(0, (sum, w) => sum + w.totalVolume);
    final totalReps = workouts.fold<int>(0, (sum, w) => sum + w.totalReps);
    final totalMinutes =
    workouts.fold<int>(0, (sum, w) => sum + w.duration.inMinutes);
    final streak = _calculateStreak(workouts);

    return OverviewStats(
      totalWorkouts: workouts.length,
      thisWeekWorkouts: thisWeekWorkouts,
      thisMonthWorkouts: thisMonthWorkouts,
      totalSets: totalSets,
      totalVolume: totalVolume,
      totalReps: totalReps,
      totalMinutes: totalMinutes,
      currentStreak: streak.current,
      longestStreak: streak.longest,
    );
  }

  // ═══════════════════════ PRs ═══════════════════════

  List<PersonalRecord> calculatePRs(List<WorkoutSession> workouts) {
    final Map<String, PersonalRecord> prs = {};

    for (final workout in workouts) {
      for (final exercise in workout.exercises) {
        if (exercise.sets.isEmpty) continue;

        final maxWeight = exercise.sets
            .map((s) => s.weight)
            .reduce((a, b) => a > b ? a : b);
        final maxVolume = exercise.sets
            .map((s) => s.weight * s.reps)
            .reduce((a, b) => a > b ? a : b);

        final existing = prs[exercise.exerciseName];

        if (existing == null || maxWeight > existing.maxWeight) {
          final bestSet =
          exercise.sets.reduce((a, b) => a.weight > b.weight ? a : b);
          prs[exercise.exerciseName] = PersonalRecord(
            exerciseName: exercise.exerciseName,
            muscleGroup: exercise.muscleGroup,
            maxWeight: maxWeight,
            maxWeightReps: bestSet.reps,
            maxVolume: maxVolume,
            date: workout.date,
            isNew: existing != null && maxWeight > existing.maxWeight,
          );
        }
      }
    }

    final prList = prs.values.toList();
    prList.sort((a, b) => b.maxWeight.compareTo(a.maxWeight));
    return prList;
  }

  // ═══════════════════════ Body Weight ═══════════════════════

  BodyWeightStats calculateBodyWeightStats(List<BodyWeight> weights) {
    if (weights.isEmpty) return BodyWeightStats.empty();

    final sorted = List<BodyWeight>.from(weights)
      ..sort((a, b) => a.date.compareTo(b.date));

    final current = sorted.last.weight;
    final first = sorted.first.weight;
    final totalChange = current - first;

    final oneMonthAgo = DateTime.now().subtract(const Duration(days: 30));
    final monthWeights =
    sorted.where((w) => w.date.isAfter(oneMonthAgo)).toList();
    final monthlyChange = monthWeights.length >= 2
        ? monthWeights.last.weight - monthWeights.first.weight
        : 0.0;

    final oneWeekAgo = DateTime.now().subtract(const Duration(days: 7));
    final weekWeights =
    sorted.where((w) => w.date.isAfter(oneWeekAgo)).toList();
    final weeklyChange = weekWeights.length >= 2
        ? weekWeights.last.weight - weekWeights.first.weight
        : 0.0;

    final allWeights = sorted.map((w) => w.weight);
    final average = allWeights.reduce((a, b) => a + b) / sorted.length;

    return BodyWeightStats(
      currentWeight: current,
      startWeight: first,
      totalChange: totalChange,
      monthlyChange: monthlyChange,
      weeklyChange: weeklyChange,
      averageWeight: average,
      lowestWeight: allWeights.reduce((a, b) => a < b ? a : b),
      highestWeight: allWeights.reduce((a, b) => a > b ? a : b),
      totalRecords: weights.length,
    );
  }

  // ═══════════════════════ ⭐ BMI Analysis ═══════════════════════

  /// تحليل BMI شامل
  BMIAnalysis? analyzeBMI({
    required UserModel user,
    required double currentWeight,
  }) {
    if (user.height == null || user.height! <= 0) return null;

    final bmi = user.calculateBMI(currentWeight);
    if (bmi == null) return null;

    final category = user.getBMICategory(bmi);
    final idealRange = user.idealWeightRange;
    final advice = user.getWeightAdvice(currentWeight);

    final BMIStatus status;
    if (bmi < 18.5) {
      status = BMIStatus.underweight;
    } else if (bmi < 25) {
      status = BMIStatus.normal;
    } else if (bmi < 30) {
      status = BMIStatus.overweight;
    } else {
      status = BMIStatus.obese;
    }

    return BMIAnalysis(
      bmi: bmi,
      category: category,
      status: status,
      idealMinWeight: idealRange?.min ?? 0,
      idealMaxWeight: idealRange?.max ?? 0,
      advice: advice ?? '',
      currentWeight: currentWeight,
    );
  }

  // ═══════════════════════ ⭐ Goal Tracking ═══════════════════════

  /// تتبع التقدم نحو الهدف
  GoalProgress? analyzeGoal({
    required UserModel user,
    required double currentWeight,
    required List<BodyWeight> weights,
  }) {
    if (user.targetWeight == null || user.initialWeight == null) {
      return null;
    }

    final target = user.targetWeight!;
    final initial = user.initialWeight!;
    final current = currentWeight;

    // الفرق الكلي المطلوب
    final totalChange = (target - initial).abs();
    if (totalChange == 0) return null;

    // الفرق اللي تم
    final achieved = (initial - current).abs();
    final remaining = (current - target).abs();

    // النسبة المئوية
    double progress = (achieved / totalChange).clamp(0.0, 1.0);

    // تحديد الاتجاه
    final GoalDirection direction =
    target > initial ? GoalDirection.gain : GoalDirection.lose;

    // هل وصل للهدف؟
    final bool achieved_ = (direction == GoalDirection.lose && current <= target) ||
        (direction == GoalDirection.gain && current >= target);

    // التوقع: كم أسبوع متبقي؟
    int? weeksToGoal;
    if (weights.length >= 2 && !achieved_) {
      final sorted = List<BodyWeight>.from(weights)
        ..sort((a, b) => a.date.compareTo(b.date));

      // متوسط التغيير الأسبوعي
      final firstDate = sorted.first.date;
      final lastDate = sorted.last.date;
      final daysDiff = lastDate.difference(firstDate).inDays;

      if (daysDiff > 0) {
        final weightChange =
        (sorted.last.weight - sorted.first.weight).abs();
        final weeklyRate = (weightChange / daysDiff) * 7;

        if (weeklyRate > 0) {
          weeksToGoal = (remaining / weeklyRate).ceil();
        }
      }
    }

    return GoalProgress(
      initialWeight: initial,
      currentWeight: current,
      targetWeight: target,
      remaining: remaining,
      progress: progress,
      direction: direction,
      isAchieved: achieved_,
      weeksToGoal: weeksToGoal,
    );
  }

  // ═══════════════════════ Streak ═══════════════════════

  _StreakResult _calculateStreak(List<WorkoutSession> workouts) {
    if (workouts.isEmpty) return _StreakResult(current: 0, longest: 0);

    final sorted = List<WorkoutSession>.from(workouts)
      ..sort((a, b) => b.date.compareTo(a.date));

    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    final lastWorkout = sorted.first;
    final lastWorkoutDate = DateTime(
      lastWorkout.date.year,
      lastWorkout.date.month,
      lastWorkout.date.day,
    );

    final daysSinceLastWorkout =
        todayDate.difference(lastWorkoutDate).inDays;

    if (daysSinceLastWorkout > 3) {
      return _StreakResult(
        current: 0,
        longest: _calculateLongestStreak(sorted),
      );
    }

    int currentStreak = 1;
    DateTime lastDate = lastWorkoutDate;

    for (int i = 1; i < sorted.length; i++) {
      final workoutDate = DateTime(
        sorted[i].date.year,
        sorted[i].date.month,
        sorted[i].date.day,
      );

      if (workoutDate == lastDate) continue;

      final diff = lastDate.difference(workoutDate).inDays;
      if (diff <= 3) {
        currentStreak++;
        lastDate = workoutDate;
      } else {
        break;
      }
    }

    return _StreakResult(
      current: currentStreak,
      longest: _calculateLongestStreak(sorted),
    );
  }

  int _calculateLongestStreak(List<WorkoutSession> sortedWorkouts) {
    if (sortedWorkouts.isEmpty) return 0;

    final uniqueDays = sortedWorkouts
        .map((w) => DateTime(w.date.year, w.date.month, w.date.day))
        .toSet()
        .toList()
      ..sort((a, b) => a.compareTo(b));

    if (uniqueDays.isEmpty) return 0;

    int longestStreak = 1;
    int currentStreak = 1;

    for (int i = 1; i < uniqueDays.length; i++) {
      final diff = uniqueDays[i].difference(uniqueDays[i - 1]).inDays;
      if (diff <= 3) {
        currentStreak++;
        if (currentStreak > longestStreak) longestStreak = currentStreak;
      } else {
        currentStreak = 1;
      }
    }

    return longestStreak;
  }
}

// ═══════════════════════ Stats Models ═══════════════════════

class OverviewStats {
  final int totalWorkouts;
  final int thisWeekWorkouts;
  final int thisMonthWorkouts;
  final int totalSets;
  final double totalVolume;
  final int totalReps;
  final int totalMinutes;
  final int currentStreak;
  final int longestStreak;

  const OverviewStats({
    required this.totalWorkouts,
    required this.thisWeekWorkouts,
    required this.thisMonthWorkouts,
    required this.totalSets,
    required this.totalVolume,
    required this.totalReps,
    required this.totalMinutes,
    required this.currentStreak,
    required this.longestStreak,
  });

  factory OverviewStats.empty() => const OverviewStats(
    totalWorkouts: 0, thisWeekWorkouts: 0, thisMonthWorkouts: 0,
    totalSets: 0, totalVolume: 0, totalReps: 0, totalMinutes: 0,
    currentStreak: 0, longestStreak: 0,
  );

  int get totalHours => (totalMinutes / 60).round();
}

class PersonalRecord {
  final String exerciseName;
  final String muscleGroup;
  final double maxWeight;
  final int maxWeightReps;
  final double maxVolume;
  final DateTime date;
  final bool isNew;

  const PersonalRecord({
    required this.exerciseName,
    required this.muscleGroup,
    required this.maxWeight,
    required this.maxWeightReps,
    required this.maxVolume,
    required this.date,
    this.isNew = false,
  });
}

class BodyWeightStats {
  final double currentWeight;
  final double startWeight;
  final double totalChange;
  final double monthlyChange;
  final double weeklyChange;
  final double averageWeight;
  final double lowestWeight;
  final double highestWeight;
  final int totalRecords;

  const BodyWeightStats({
    required this.currentWeight,
    required this.startWeight,
    required this.totalChange,
    required this.monthlyChange,
    required this.weeklyChange,
    required this.averageWeight,
    required this.lowestWeight,
    required this.highestWeight,
    required this.totalRecords,
  });

  factory BodyWeightStats.empty() => const BodyWeightStats(
    currentWeight: 0, startWeight: 0, totalChange: 0,
    monthlyChange: 0, weeklyChange: 0, averageWeight: 0,
    lowestWeight: 0, highestWeight: 0, totalRecords: 0,
  );
}

// ⭐ BMI Analysis
enum BMIStatus { underweight, normal, overweight, obese }

class BMIAnalysis {
  final double bmi;
  final String category;
  final BMIStatus status;
  final double idealMinWeight;
  final double idealMaxWeight;
  final String advice;
  final double currentWeight;

  const BMIAnalysis({
    required this.bmi,
    required this.category,
    required this.status,
    required this.idealMinWeight,
    required this.idealMaxWeight,
    required this.advice,
    required this.currentWeight,
  });

  bool get isUnderweight => status == BMIStatus.underweight;
  bool get isNormal => status == BMIStatus.normal;
  bool get isOverweight => status == BMIStatus.overweight;
  bool get isObese => status == BMIStatus.obese;
}

// ⭐ Goal Progress
enum GoalDirection { lose, gain }

class GoalProgress {
  final double initialWeight;
  final double currentWeight;
  final double targetWeight;
  final double remaining;
  final double progress;
  final GoalDirection direction;
  final bool isAchieved;
  final int? weeksToGoal;

  const GoalProgress({
    required this.initialWeight,
    required this.currentWeight,
    required this.targetWeight,
    required this.remaining,
    required this.progress,
    required this.direction,
    required this.isAchieved,
    this.weeksToGoal,
  });

  String get directionText =>
      direction == GoalDirection.lose ? 'فقدان' : 'كسب';

  String get directionEmoji =>
      direction == GoalDirection.lose ? '📉' : '📈';
}

class _StreakResult {
  final int current;
  final int longest;
  const _StreakResult({required this.current, required this.longest});
}