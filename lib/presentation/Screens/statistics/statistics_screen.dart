// 📍 المسار: lib/presentation/Screens/statistics/statistics_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../Providers/auth_provider.dart';
import '../../../Providers/workout_provider.dart';
import '../../../data/services/statistics_service.dart';
import '../../../data/models/body_weight_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/Utils/helpers.dart';
import '../../../core/Utils/haptic_helper.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  final StatisticsService _statsService = const StatisticsService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('الإحصائيات 📊'),
      ),
      body: Consumer<WorkoutProvider>(
        builder: (context, workout, _) {
          final overview = _statsService.calculateOverview(workout.workouts);
          final prs = _statsService.calculatePRs(workout.workouts);
          final bodyWeightStats =
          _statsService.calculateBodyWeightStats(workout.bodyWeights);
          final insights = _statsService.generateInsights(
            workouts: workout.workouts,
            bodyWeights: workout.bodyWeights,
            overview: overview,
            prs: prs,
          );

          return RefreshIndicator(
            onRefresh: () async {
              HapticHelper.light();
              final auth =
              Provider.of<AuthProvider>(context, listen: false);
              if (auth.userId != null) {
                await workout.loadData(auth.userId!);
              }
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ═══════════ نظرة عامة ═══════════
                _OverviewCard(stats: overview)
                    .animate()
                    .fadeIn()
                    .slideY(begin: -0.2),
                const SizedBox(height: 16),

                // ═══════════ وزن الجسم ═══════════
                _BodyWeightCard(
                  stats: bodyWeightStats,
                  weights: workout.bodyWeights,
                  onAddWeight: () => _showAddWeightDialog(context),
                )
                    .animate()
                    .fadeIn(delay: 100.ms)
                    .slideY(begin: 0.2),
                const SizedBox(height: 16),

                // ═══════════ PRs ═══════════
                if (prs.isNotEmpty) ...[
                  _PRsCard(prs: prs)
                      .animate()
                      .fadeIn(delay: 200.ms)
                      .slideY(begin: 0.2),
                  const SizedBox(height: 16),
                ],

                // ═══════════ Smart Insights ═══════════
                _InsightsCard(insights: insights)
                    .animate()
                    .fadeIn(delay: 300.ms)
                    .slideY(begin: 0.2),

                const SizedBox(height: 32),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showAddWeightDialog(BuildContext context) {
    HapticHelper.light();

    final controller = TextEditingController();
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Row(
          children: [
            Icon(Icons.monitor_weight, color: AppTheme.accentOrange),
            SizedBox(width: 8),
            Text('سجل وزنك'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'الوزن (كجم)',
                hintText: '75.5',
                prefixIcon: Icon(Icons.monitor_weight),
                suffixText: 'كجم',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notesController,
              decoration: const InputDecoration(
                labelText: 'ملاحظة (اختياري)',
                hintText: 'بعد الفطار',
                prefixIcon: Icon(Icons.note),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              final weight = double.tryParse(controller.text);
              if (weight == null || weight <= 0) {
                HapticHelper.error();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('أدخل وزن صحيح')),
                );
                return;
              }

              HapticHelper.success();
              final auth =
              Provider.of<AuthProvider>(context, listen: false);
              Provider.of<WorkoutProvider>(context, listen: false)
                  .addBodyWeight(
                userId: auth.userId!,
                weight: weight,
                notes: notesController.text.isNotEmpty
                    ? notesController.text
                    : null,
              );

              Navigator.pop(ctx);

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('✅ تم تسجيل الوزن'),
                  backgroundColor: AppTheme.secondaryColor,
                ),
              );
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// Overview Card
// ═══════════════════════════════════════════════
class _OverviewCard extends StatelessWidget {
  final OverviewStats stats;

  const _OverviewCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.dashboard, color: AppTheme.primaryColor),
                SizedBox(width: 8),
                Text(
                  'نظرة عامة',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Streak
            if (stats.currentStreak > 0) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.accentOrange.withAlpha(77),
                      AppTheme.errorColor.withAlpha(51),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Text('🔥', style: TextStyle(fontSize: 28)),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${stats.currentStreak} يوم متتالي!',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'أطول streak: ${stats.longestStreak} يوم',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Stats Grid
            Row(
              children: [
                Expanded(
                  child: _StatBox(
                    icon: Icons.fitness_center,
                    value: '${stats.totalWorkouts}',
                    label: 'إجمالي',
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatBox(
                    icon: Icons.calendar_today,
                    value: '${stats.thisWeekWorkouts}',
                    label: 'هذا الأسبوع',
                    color: AppTheme.secondaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _StatBox(
                    icon: Icons.repeat,
                    value: '${stats.totalSets}',
                    label: 'مجموعة',
                    color: AppTheme.accentOrange,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatBox(
                    icon: Icons.monitor_weight,
                    value: Helpers.formatWeight(stats.totalVolume),
                    label: 'كجم رفعتها',
                    color: Colors.purple,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _StatBox({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withAlpha(26),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// Body Weight Card
// ═══════════════════════════════════════════════
class _BodyWeightCard extends StatelessWidget {
  final BodyWeightStats stats;
  final List<BodyWeight> weights;
  final VoidCallback onAddWeight;

  const _BodyWeightCard({
    required this.stats,
    required this.weights,
    required this.onAddWeight,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.monitor_weight,
                    color: AppTheme.accentOrange),
                const SizedBox(width: 8),
                const Text(
                  'وزن الجسم',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: onAddWeight,
                  icon: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppTheme.accentOrange.withAlpha(38),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.add,
                      color: AppTheme.accentOrange,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (weights.isEmpty) ...[
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.cardColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.monitor_weight,
                      size: 40,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'سجل وزنك الأول',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'تابع تطور وزنك',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: onAddWeight,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('سجل وزنك'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentOrange,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              // الوزن الحالي
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${Helpers.formatWeight(stats.currentWeight)} كجم',
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.accentOrange,
                          ),
                        ),
                        if (stats.totalChange != 0) ...[
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: stats.totalChange < 0
                                  ? AppTheme.secondaryColor.withAlpha(38)
                                  : AppTheme.errorColor.withAlpha(38),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${stats.totalChange > 0 ? '+' : ''}${stats.totalChange.toStringAsFixed(1)} كجم',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: stats.totalChange < 0
                                    ? AppTheme.secondaryColor
                                    : AppTheme.errorColor,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.accentOrange.withAlpha(38),
                    ),
                    child: const Icon(
                      Icons.monitor_weight,
                      color: AppTheme.accentOrange,
                      size: 32,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // آخر 5 أوزان
              ...weights.take(5).map((w) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.circle,
                        size: 6,
                        color: AppTheme.accentOrange,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${Helpers.formatWeight(w.weight)} كجم',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        Helpers.formatDate(w.date),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// PRs Card
// ═══════════════════════════════════════════════
class _PRsCard extends StatelessWidget {
  final List<PersonalRecord> prs;

  const _PRsCard({required this.prs});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Text('🏆', style: TextStyle(fontSize: 22)),
                SizedBox(width: 8),
                Text(
                  'Personal Records',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...prs.take(10).map((pr) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: pr.isNew
                              ? [Colors.amber, AppTheme.accentOrange]
                              : [
                            AppTheme.primaryColor.withAlpha(102),
                            AppTheme.secondaryColor.withAlpha(102),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Text(
                          pr.isNew ? '🏆' : '💪',
                          style: const TextStyle(fontSize: 20),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  pr.exerciseName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (pr.isNew)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.amber,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    'NEW!',
                                    style: TextStyle(
                                      color: Colors.black,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${Helpers.formatWeight(pr.maxWeight)} كجم × ${pr.maxWeightReps} reps',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// Smart Insights Card
// ═══════════════════════════════════════════════
class _InsightsCard extends StatelessWidget {
  final List<SmartInsight> insights;

  const _InsightsCard({required this.insights});

  Color _getInsightColor(InsightType type) {
    switch (type) {
      case InsightType.positive:
        return AppTheme.secondaryColor;
      case InsightType.warning:
        return AppTheme.accentOrange;
      case InsightType.achievement:
        return Colors.amber;
      case InsightType.milestone:
        return Colors.purple;
      case InsightType.info:
        return AppTheme.primaryColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.lightbulb, color: Colors.amber),
                SizedBox(width: 8),
                Text(
                  'رؤى ذكية',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...insights.map((insight) {
              final color = _getInsightColor(insight.type);
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withAlpha(26),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: color.withAlpha(77),
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      insight.icon,
                      style: const TextStyle(fontSize: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            insight.title,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: color,
                            ),
                          ),
                          Text(
                            insight.description,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}