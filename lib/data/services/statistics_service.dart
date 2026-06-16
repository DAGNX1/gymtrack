// 📍 المسار: lib/data/services/statistics_service.dart

import '../models/workout_session_model.dart';
import '../models/body_weight_model.dart';
import '../models/exercise_model.dart';

/// خدمة حساب الإحصائيات الذكية
class StatisticsService {
  const StatisticsService();

  // ═══════════════════════ Overview Stats ═══════════════════════

  /// إحصائيات عامة
  OverviewStats calculateOverview(List<WorkoutSession> workouts) {
    if (workouts.isEmpty) return OverviewStats.empty();

    final now = DateTime.now();

    // هذا الأسبوع (من السبت)
    final daysSinceSaturday = (now.weekday % 7 + 1);
    final weekStart = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: daysSinceSaturday));
    final thisWeekWorkouts =
        workouts.where((w) => w.date.isAfter(weekStart)).length;

    // هذا الشهر
    final monthStart = DateTime(now.year, now.month, 1);
    final thisMonthWorkouts =
        workouts.where((w) => w.date.isAfter(monthStart)).length;

    // إجمالي
    final totalSets = workouts.fold<int>(0, (sum, w) => sum + w.totalSets);
    final totalVolume =
    workouts.fold<double>(0, (sum, w) => sum + w.totalVolume);
    final totalReps = workouts.fold<int>(0, (sum, w) => sum + w.totalReps);
    final totalMinutes =
    workouts.fold<int>(0, (sum, w) => sum + w.duration.inMinutes);

    // Streak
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

  // ═══════════════════════ Personal Records ═══════════════════════

  /// حساب الـ PRs لكل تمرين
  List<PersonalRecord> calculatePRs(List<WorkoutSession> workouts) {
    final Map<String, PersonalRecord> prs = {};

    for (final workout in workouts) {
      for (final exercise in workout.exercises) {
        if (exercise.sets.isEmpty) continue;

        // أعلى وزن
        final maxWeight = exercise.sets
            .map((s) => s.weight)
            .reduce((a, b) => a > b ? a : b);

        // أعلى volume في set واحد
        final maxVolume = exercise.sets
            .map((s) => s.weight * s.reps)
            .reduce((a, b) => a > b ? a : b);

        final existing = prs[exercise.exerciseName];

        if (existing == null || maxWeight > existing.maxWeight) {
          // PR جديد!
          final bestSet = exercise.sets.reduce(
                (a, b) => a.weight > b.weight ? a : b,
          );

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

    // ترتيب بأعلى وزن
    final prList = prs.values.toList();
    prList.sort((a, b) => b.maxWeight.compareTo(a.maxWeight));

    return prList;
  }

  // ═══════════════════════ Exercise Progress ═══════════════════════

  /// تتبع تطور تمرين معين
  List<ExerciseProgressPoint> getExerciseProgress(
      List<WorkoutSession> workouts,
      String exerciseName,
      ) {
    final List<ExerciseProgressPoint> points = [];

    for (final workout in workouts) {
      for (final exercise in workout.exercises) {
        if (exercise.exerciseName == exerciseName &&
            exercise.sets.isNotEmpty) {
          final maxWeight = exercise.sets
              .map((s) => s.weight)
              .reduce((a, b) => a > b ? a : b);
          final totalVolume = exercise.totalVolume;

          points.add(ExerciseProgressPoint(
            date: workout.date,
            maxWeight: maxWeight,
            totalVolume: totalVolume,
            totalSets: exercise.sets.length,
            totalReps: exercise.totalReps,
          ));
        }
      }
    }

    points.sort((a, b) => a.date.compareTo(b.date));
    return points;
  }

  /// كل التمارين اللي ليها تقدم (أكتر من مرة)
  Map<String, List<ExerciseProgressPoint>> getAllExerciseProgress(
      List<WorkoutSession> workouts,
      ) {
    final Map<String, List<ExerciseProgressPoint>> progress = {};

    for (final workout in workouts) {
      for (final exercise in workout.exercises) {
        if (exercise.sets.isEmpty) continue;

        progress.putIfAbsent(exercise.exerciseName, () => []);

        final maxWeight = exercise.sets
            .map((s) => s.weight)
            .reduce((a, b) => a > b ? a : b);

        progress[exercise.exerciseName]!.add(ExerciseProgressPoint(
          date: workout.date,
          maxWeight: maxWeight,
          totalVolume: exercise.totalVolume,
          totalSets: exercise.sets.length,
          totalReps: exercise.totalReps,
        ));
      }
    }

    // ترتيب كل تمرين حسب التاريخ
    for (final points in progress.values) {
      points.sort((a, b) => a.date.compareTo(b.date));
    }

    return progress;
  }

  // ═══════════════════════ Body Weight ═══════════════════════

  /// تحليل وزن الجسم
  BodyWeightStats calculateBodyWeightStats(List<BodyWeight> weights) {
    if (weights.isEmpty) return BodyWeightStats.empty();

    final sorted = List<BodyWeight>.from(weights)
      ..sort((a, b) => a.date.compareTo(b.date));

    final current = sorted.last.weight;
    final first = sorted.first.weight;
    final totalChange = current - first;

    // آخر شهر
    final oneMonthAgo = DateTime.now().subtract(const Duration(days: 30));
    final monthWeights =
    sorted.where((w) => w.date.isAfter(oneMonthAgo)).toList();
    final monthlyChange = monthWeights.length >= 2
        ? monthWeights.last.weight - monthWeights.first.weight
        : 0.0;

    // آخر أسبوع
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

  // ═══════════════════════ Smart Insights ═══════════════════════

  /// رؤى ذكية بناءً على البيانات
  List<SmartInsight> generateInsights({
    required List<WorkoutSession> workouts,
    required List<BodyWeight> bodyWeights,
    required OverviewStats overview,
    required List<PersonalRecord> prs,
  }) {
    final List<SmartInsight> insights = [];

    // 1. Streak
    if (overview.currentStreak > 0) {
      insights.add(SmartInsight(
        icon: '🔥',
        title: '${overview.currentStreak} أيام متتالية!',
        description: 'استمر كده وما توقفش',
        type: InsightType.positive,
      ));
    }

    // 2. هذا الأسبوع
    if (overview.thisWeekWorkouts >= 3) {
      insights.add(SmartInsight(
        icon: '💪',
        title: 'أسبوع ممتاز!',
        description: '${overview.thisWeekWorkouts} تمارين هذا الأسبوع',
        type: InsightType.positive,
      ));
    } else if (overview.thisWeekWorkouts == 0 && workouts.isNotEmpty) {
      insights.add(SmartInsight(
        icon: '⚠️',
        title: 'مفيش تمارين الأسبوع ده',
        description: 'حاول تتمرن مرة واحدة على الأقل',
        type: InsightType.warning,
      ));
    }

    // 3. PRs جديدة
    final newPRs = prs.where((pr) => pr.isNew).toList();
    if (newPRs.isNotEmpty) {
      for (final pr in newPRs.take(2)) {
        insights.add(SmartInsight(
          icon: '🏆',
          title: 'PR جديد في ${pr.exerciseName}!',
          description: '${pr.maxWeight} كجم × ${pr.maxWeightReps} reps',
          type: InsightType.achievement,
        ));
      }
    }

    // 4. Volume
    if (overview.totalVolume > 10000) {
      insights.add(SmartInsight(
        icon: '🏋️',
        title: 'رفعت أكتر من ${(overview.totalVolume / 1000).toStringAsFixed(1)} طن!',
        description: 'إجمالي الأوزان اللي رفعتها',
        type: InsightType.milestone,
      ));
    }

    // 5. وزن الجسم
    if (bodyWeights.length >= 2) {
      final stats = calculateBodyWeightStats(bodyWeights);
      if (stats.weeklyChange < 0) {
        insights.add(SmartInsight(
          icon: '📉',
          title: 'وزنك نقص ${stats.weeklyChange.abs().toStringAsFixed(1)} كجم هذا الأسبوع',
          description: 'استمر!',
          type: InsightType.positive,
        ));
      } else if (stats.weeklyChange > 1) {
        insights.add(SmartInsight(
          icon: '📈',
          title: 'وزنك زاد ${stats.weeklyChange.toStringAsFixed(1)} كجم',
          description: 'راقب نظامك الغذائي',
          type: InsightType.warning,
        ));
      }
    }

    // 6. لو مفيش insights
    if (insights.isEmpty) {
      insights.add(SmartInsight(
        icon: '💡',
        title: 'ابدأ تمارينك!',
        description: 'سجل تمارينك عشان نبدأ نحللها',
        type: InsightType.info,
      ));
    }

    return insights;
  }

  // ═══════════════════════ Streak (3 أيام) ═══════════════════════

  _StreakResult _calculateStreak(List<WorkoutSession> workouts) {
    if (workouts.isEmpty) return _StreakResult(current: 0, longest: 0);

    // ترتيب التمارين من الأحدث للأقدم
    final sorted = List<WorkoutSession>.from(workouts)
      ..sort((a, b) => b.date.compareTo(a.date));

    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);

    // آخر تمرين
    final lastWorkout = sorted.first;
    final lastWorkoutDate = DateTime(
      lastWorkout.date.year,
      lastWorkout.date.month,
      lastWorkout.date.day,
    );

    // ⭐ لو آخر تمرين أكتر من 3 أيام → الشعلة انطفت
    final daysSinceLastWorkout =
        todayDate.difference(lastWorkoutDate).inDays;

    if (daysSinceLastWorkout > 3) {
      return _StreakResult(
        current: 0,
        longest: _calculateLongestStreak3Days(sorted),
      );
    }

    // ⭐ حساب الـ Streak الحالي (بقاعدة 3 أيام)
    int currentStreak = 1; // أول تمرين محسوب
    DateTime lastDate = lastWorkoutDate;

    for (int i = 1; i < sorted.length; i++) {
      final workoutDate = DateTime(
        sorted[i].date.year,
        sorted[i].date.month,
        sorted[i].date.day,
      );

      // لو نفس اليوم → تخطي
      if (workoutDate == lastDate) continue;

      // ⭐ لو الفرق 3 أيام أو أقل → الشعلة مستمرة
      final diff = lastDate.difference(workoutDate).inDays;
      if (diff <= 3) {
        currentStreak++;
        lastDate = workoutDate;
      } else {
        // الشعلة انقطعت
        break;
      }
    }

    return _StreakResult(
      current: currentStreak,
      longest: _calculateLongestStreak3Days(sorted),
    );
  }

  /// حساب أطول streak (بقاعدة 3 أيام)
  int _calculateLongestStreak3Days(List<WorkoutSession> sortedWorkouts) {
    if (sortedWorkouts.isEmpty) return 0;

    // استخراج أيام فريدة مرتبة من الأقدم للأحدث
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

      // ⭐ لو الفرق 3 أيام أو أقل → الشعلة مستمرة
      if (diff <= 3) {
        currentStreak++;
        if (currentStreak > longestStreak) {
          longestStreak = currentStreak;
        }
      } else {
        currentStreak = 1;
      }
    }

    return longestStreak;
  }
  // ═══════════════════════ Muscle Distribution ═══════════════════════

  /// توزيع العضلات
  Map<String, int> getMuscleDistribution(List<WorkoutSession> workouts) {
    final Map<String, int> distribution = {};

    for (final workout in workouts) {
      for (final exercise in workout.exercises) {
        distribution.update(
          exercise.muscleGroup,
              (count) => count + 1,
          ifAbsent: () => 1,
        );
      }
    }

    return distribution;
  }
}

// ═══════════════════════ Models ═══════════════════════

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
    totalWorkouts: 0,
    thisWeekWorkouts: 0,
    thisMonthWorkouts: 0,
    totalSets: 0,
    totalVolume: 0,
    totalReps: 0,
    totalMinutes: 0,
    currentStreak: 0,
    longestStreak: 0,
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

class ExerciseProgressPoint {
  final DateTime date;
  final double maxWeight;
  final double totalVolume;
  final int totalSets;
  final int totalReps;

  const ExerciseProgressPoint({
    required this.date,
    required this.maxWeight,
    required this.totalVolume,
    required this.totalSets,
    required this.totalReps,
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
    currentWeight: 0,
    startWeight: 0,
    totalChange: 0,
    monthlyChange: 0,
    weeklyChange: 0,
    averageWeight: 0,
    lowestWeight: 0,
    highestWeight: 0,
    totalRecords: 0,
  );
}

enum InsightType {
  positive,
  warning,
  achievement,
  milestone,
  info,
}

class SmartInsight {
  final String icon;
  final String title;
  final String description;
  final InsightType type;

  const SmartInsight({
    required this.icon,
    required this.title,
    required this.description,
    required this.type,
  });
}

class _StreakResult {
  final int current;
  final int longest;

  const _StreakResult({required this.current, required this.longest});
}