// 📍 المسار: lib/presentation/Screens/plan/weekly_plan_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../data/models/workout_plan_model.dart';
import '../../../Providers/auth_provider.dart';
import '../../../Providers/plan_provider.dart';
import '../../../Providers/workout_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/Utils/haptic_helper.dart';
import '../../../core/Utils/page_transitions.dart';
import '../../widgets/loading_skeleton.dart';
import '../exercises_management/manage_exercises_screen.dart';
import 'edit_day_plan_screen.dart';

class WeeklyPlanScreen extends StatefulWidget {
  const WeeklyPlanScreen({super.key});

  @override
  State<WeeklyPlanScreen> createState() => _WeeklyPlanScreenState();
}

class _WeeklyPlanScreenState extends State<WeeklyPlanScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPlan());
  }

  Future<void> _loadPlan() async {
    if (!mounted) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.userId == null) return;

    final planProvider = Provider.of<PlanProvider>(context, listen: false);
    final workoutProvider =
    Provider.of<WorkoutProvider>(context, listen: false);

    await planProvider.loadWeeklyPlan(auth.userId!);
    if (!mounted) return;

    await planProvider.updateLastWeightsFromWorkouts(
      auth.userId!,
      workoutProvider.workouts,
    );
  }

  Future<void> _cancelPostponement(DayPlan day) async {
    HapticHelper.success();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final planProvider = Provider.of<PlanProvider>(context, listen: false);

    final postponedToName = DayPlan.getDayName(day.postponedToDay!);
    await planProvider.cancelPostponement(auth.userId!, day);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '✅ تم إلغاء تأجيل "${day.workoutName}" من $postponedToName'),
          backgroundColor: AppTheme.secondaryColor,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _openManageExercises() {
    HapticHelper.light();
    Navigator.push(
      context,
      PageTransitions.slideFromRight(
        const ManageExercisesScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false, // ⭐ مهم: شيل زرار الرجوع
        title: const Text('خطتي الأسبوعية 📅'),
        actions: [
          IconButton(
            icon: const Icon(Icons.list_alt),
            tooltip: 'قائمة التمارين',
            onPressed: _openManageExercises,
          ),
        ],
      ),
      body: Consumer<PlanProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: const [
                LoadingSkeleton(height: 100),
                SizedBox(height: 12),
                LoadingSkeleton(height: 100),
                SizedBox(height: 12),
                LoadingSkeleton(height: 100),
                SizedBox(height: 12),
                LoadingSkeleton(height: 100),
                SizedBox(height: 12),
                LoadingSkeleton(height: 100),
                SizedBox(height: 12),
                LoadingSkeleton(height: 100),
                SizedBox(height: 12),
                LoadingSkeleton(height: 100),
              ],
            );
          }

          final today = DateTime.now().weekday;

          final uniqueDays = <int, DayPlan>{};
          for (final plan in provider.weeklyPlan) {
            uniqueDays[plan.dayOfWeek] = plan;
          }
          final sortedPlan = PlanProvider.daysOrder
              .where((day) => uniqueDays.containsKey(day))
              .map((day) => uniqueDays[day]!)
              .toList();

          return RefreshIndicator(
            onRefresh: () async {
              HapticHelper.light();
              await _loadPlan();
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ...sortedPlan.asMap().entries.map((entry) {
                  final index = entry.key;
                  final day = entry.value;
                  return _DayPlanCard(
                    day: day,
                    isToday: day.dayOfWeek == today,
                    onTap: () => _editDay(day),
                    onCancelPostponement: day.postponedToDay != null
                        ? () => _cancelPostponement(day)
                        : null,
                  )
                      .animate()
                      .fadeIn(delay: (index * 60).ms)
                      .slideX(begin: 0.2);
                }),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _editDay(DayPlan day) async {
    HapticHelper.light();
    final result = await Navigator.push<bool>(
      context,
      PageTransitions.slideFromRight(
        EditDayPlanScreen(dayPlan: day),
      ),
    );

    if (mounted && result == true) {
      await _loadPlan();
    }
  }
}

// ════════════════════════════════════════════════════════════
// Day Plan Card (نفس الكود زي ما هو)
// ════════════════════════════════════════════════════════════
class _DayPlanCard extends StatelessWidget {
  final DayPlan day;
  final bool isToday;
  final VoidCallback onTap;
  final VoidCallback? onCancelPostponement;

  const _DayPlanCard({
    required this.day,
    required this.isToday,
    required this.onTap,
    this.onCancelPostponement,
  });

  @override
  Widget build(BuildContext context) {
    final isPostponed = day.postponedToDay != null;
    final postponedToName =
    isPostponed ? DayPlan.getDayName(day.postponedToDay!) : null;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isToday
            ? const BorderSide(color: AppTheme.secondaryColor, width: 2)
            : isPostponed
            ? const BorderSide(color: AppTheme.accentOrange, width: 1)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: day.isRestDay
                          ? AppTheme.textSecondary.withAlpha(51)
                          : isPostponed
                          ? AppTheme.accentOrange.withAlpha(51)
                          : AppTheme.primaryColor.withAlpha(51),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Icon(
                        day.isRestDay
                            ? Icons.bedtime
                            : isPostponed
                            ? Icons.schedule
                            : Icons.fitness_center,
                        color: day.isRestDay
                            ? AppTheme.textSecondary
                            : isPostponed
                            ? AppTheme.accentOrange
                            : AppTheme.primaryColor,
                        size: 28,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                day.dayName,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (isToday) ...[
                              const SizedBox(width: 8),
                              const _Badge(
                                label: 'النهاردة',
                                color: AppTheme.secondaryColor,
                              ),
                            ],
                            if (isPostponed) ...[
                              const SizedBox(width: 8),
                              const _Badge(
                                label: 'مؤجل',
                                color: AppTheme.accentOrange,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          day.isRestDay ? 'يوم راحة 😴' : day.workoutName,
                          style: TextStyle(
                            fontSize: 14,
                            color: day.isRestDay
                                ? AppTheme.textSecondary
                                : AppTheme.primaryColor,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (!day.isRestDay && day.exercises.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            '${day.exercises.length} تمارين • ${day.totalSets} sets',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (isPostponed && onCancelPostponement != null)
                    PopupMenuButton<String>(
                      icon: const Icon(
                        Icons.more_vert,
                        color: AppTheme.textSecondary,
                      ),
                      color: AppTheme.surfaceColor,
                      onSelected: (value) {
                        if (value == 'cancel') {
                          _showCancelConfirmation(context);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'cancel',
                          child: Row(
                            children: [
                              Icon(
                                Icons.cancel,
                                color: AppTheme.errorColor,
                                size: 18,
                              ),
                              SizedBox(width: 8),
                              Text('إلغاء التأجيل'),
                            ],
                          ),
                        ),
                      ],
                    )
                  else
                    const Icon(
                      Icons.chevron_left,
                      color: AppTheme.textSecondary,
                    ),
                ],
              ),
              if (isPostponed) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.accentOrange.withAlpha(26),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppTheme.accentOrange.withAlpha(77),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.schedule,
                        color: AppTheme.accentOrange,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'مؤجل إلى يوم $postponedToName',
                          style: const TextStyle(
                            color: AppTheme.accentOrange,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showCancelConfirmation(BuildContext context) {
    HapticHelper.medium();
    final postponedToName = DayPlan.getDayName(day.postponedToDay!);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: const Row(
          children: [
            Icon(Icons.cancel, color: AppTheme.errorColor),
            SizedBox(width: 8),
            Text('إلغاء التأجيل؟'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'هل تريد إلغاء تأجيل "${day.workoutName}"؟',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.accentOrange.withAlpha(26),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline,
                      color: AppTheme.accentOrange, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'هيرجع لـ${day.dayName} بدل ما هو متأجل في $postponedToName',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.accentOrange,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('تراجع'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              onCancelPostponement!();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
            ),
            child: const Text('إلغاء التأجيل'),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;

  const _Badge({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}