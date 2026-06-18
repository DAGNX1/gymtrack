import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../Providers/auth_provider.dart';
import '../../../Providers/workout_provider.dart';
import '../../../data/services/statistics_service.dart';
import '../../../data/models/body_weight_model.dart';
import '../../../data/models/user_model.dart';
import '../../../config/theme/app_theme.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/utils/haptic_helper.dart';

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
      body: Consumer2<WorkoutProvider, AuthProvider>(
        builder: (context, workout, auth, _) {
          final overview = _statsService.calculateOverview(workout.workouts);
          final prs = _statsService.calculatePRs(workout.workouts);
          final bodyWeightStats =
          _statsService.calculateBodyWeightStats(workout.bodyWeights);

          // ⭐ BMI Analysis
          BMIAnalysis? bmiAnalysis;
          if (auth.user != null && workout.bodyWeights.isNotEmpty) {
            bmiAnalysis = _statsService.analyzeBMI(
              user: auth.user!,
              currentWeight: bodyWeightStats.currentWeight,
            );
          }

          // ⭐ Goal Progress
          GoalProgress? goalProgress;
          if (auth.user != null && workout.bodyWeights.isNotEmpty) {
            goalProgress = _statsService.analyzeGoal(
              user: auth.user!,
              currentWeight: bodyWeightStats.currentWeight,
              weights: workout.bodyWeights,
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              HapticHelper.light();
              if (auth.userId != null) {
                await workout.loadData(auth.userId!);
              }
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ═══════ Streak ═══════
                _StreakCard(stats: overview)
                    .animate()
                    .fadeIn()
                    .slideY(begin: -0.2),
                const SizedBox(height: 16),

                // ═══════ Body Weight + Delete ═══════
                _BodyWeightCard(
                  stats: bodyWeightStats,
                  weights: workout.bodyWeights,
                  onAddWeight: () => _showAddWeightDialog(context),
                  onDeleteWeight: (weight) =>
                      _confirmDelete(context, workout, weight),
                ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.2),
                const SizedBox(height: 16),

                // ═══════ ⭐ BMI Analysis ═══════
                if (bmiAnalysis != null) ...[
                  _BMICard(analysis: bmiAnalysis)
                      .animate()
                      .fadeIn(delay: 150.ms)
                      .slideY(begin: 0.2),
                  const SizedBox(height: 16),
                ],

                // ═══════ ⭐ Goal Progress ═══════
                if (auth.user != null) ...[
                  _GoalCard(
                    user: auth.user!,
                    goalProgress: goalProgress,
                    currentWeight: bodyWeightStats.currentWeight,
                    onSetGoal: () => _showSetGoalDialog(context, auth),
                  ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2),
                  const SizedBox(height: 16),
                ],

                // ═══════ PRs ═══════
                if (prs.isNotEmpty)
                  _PRsCard(prs: prs)
                      .animate()
                      .fadeIn(delay: 250.ms)
                      .slideY(begin: 0.2),

                const SizedBox(height: 32),
              ],
            ),
          );
        },
      ),
    );
  }

  // ═══════════════════════ Add Weight Dialog ═══════════════════════

  void _showAddWeightDialog(BuildContext context) {
    HapticHelper.light();
    final controller = TextEditingController();
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
              final auth = Provider.of<AuthProvider>(context, listen: false);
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

  // ═══════════════════════ Delete Weight ═══════════════════════

  Future<void> _confirmDelete(
      BuildContext context,
      WorkoutProvider workout,
      BodyWeight weight,
      ) async {
    HapticHelper.medium();
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber, color: AppTheme.errorColor),
            SizedBox(width: 8),
            Text('حذف الوزن'),
          ],
        ),
        content: Text(
          'هل تريد حذف ${Helpers.formatWeight(weight.weight)} كجم بتاريخ ${Helpers.formatDate(weight.date)}؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.delete, size: 18),
            label: const Text('حذف'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    HapticHelper.success();
    await workout.deleteBodyWeight(weight.id);

    messenger.showSnackBar(
      const SnackBar(
        content: Text('🗑️ تم حذف الوزن'),
        backgroundColor: AppTheme.errorColor,
      ),
    );
  }
  // ═══════════════════════ Set Goal Dialog ═══════════════════════

  void _showSetGoalDialog(BuildContext context, AuthProvider auth) {
    HapticHelper.light();
    final controller = TextEditingController(
      text: auth.user?.targetWeight?.toStringAsFixed(1) ?? '',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.flag, color: AppTheme.primaryColor),
            SizedBox(width: 8),
            Text('حدد هدفك'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'ما هو الوزن اللي عايز توصله؟',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'الوزن المستهدف (كجم)',
                hintText: '75',
                prefixIcon: Icon(Icons.flag),
                suffixText: 'كجم',
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withAlpha(26),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline,
                      color: AppTheme.primaryColor, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'هنحسبلك التقدم والمتوقع توصل في كام أسبوع',
                      style: TextStyle(
                          fontSize: 11, color: AppTheme.primaryColor),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (auth.user?.targetWeight != null)
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await auth.updateProfile(clearTargetWeight: true);
                if (context.mounted) {
                  HapticHelper.medium();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('🗑️ تم إلغاء الهدف'),
                      backgroundColor: AppTheme.errorColor,
                    ),
                  );
                }
              },
              child: const Text(
                'إلغاء الهدف',
                style: TextStyle(color: AppTheme.errorColor),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              final target = double.tryParse(controller.text);
              if (target == null || target < 30 || target > 250) {
                HapticHelper.error();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('أدخل وزن صحيح (30-250)')),
                );
                return;
              }
              Navigator.pop(ctx);
              HapticHelper.success();
              await auth.updateProfile(targetWeight: target);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('🎯 تم تحديد الهدف: $target كجم'),
                    backgroundColor: AppTheme.secondaryColor,
                  ),
                );
              }
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════ Streak Card ═══════════════════════

class _StreakCard extends StatelessWidget {
  final OverviewStats stats;
  const _StreakCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final isActive = stats.currentStreak > 0;

    return Card(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: isActive
              ? LinearGradient(
            colors: [
              AppTheme.accentOrange.withAlpha(77),
              AppTheme.errorColor.withAlpha(51),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
              : null,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive
                    ? Colors.white.withAlpha(51)
                    : AppTheme.cardColor,
                boxShadow: isActive
                    ? [
                  BoxShadow(
                    color: AppTheme.accentOrange.withAlpha(102),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ]
                    : null,
              ),
              child: Center(
                child: Text(
                  isActive ? '🔥' : '❄️',
                  style: const TextStyle(fontSize: 42),
                ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(
                        child: Text(
                          '${stats.currentStreak}',
                          style: TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                            color: isActive
                                ? Colors.white
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          isActive ? 'شعلة 🔥' : 'مطفية',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isActive
                                ? Colors.white
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isActive
                          ? Colors.white.withAlpha(51)
                          : AppTheme.primaryColor.withAlpha(38),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('👑', style: TextStyle(fontSize: 13)),
                        const SizedBox(width: 6),
                        Text(
                          'أعلى: ${stats.longestStreak}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isActive
                                ? Colors.white
                                : AppTheme.primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isActive
                        ? 'استمر! 💪'
                        : 'ابدأ تمرين 🔥',
                    style: TextStyle(
                      fontSize: 11,
                      color: isActive
                          ? Colors.white.withAlpha(204)
                          : AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════ Body Weight Card ═══════════════════════

class _BodyWeightCard extends StatelessWidget {
  final BodyWeightStats stats;
  final List<BodyWeight> weights;
  final VoidCallback onAddWeight;
  final Function(BodyWeight) onDeleteWeight;

  const _BodyWeightCard({
    required this.stats,
    required this.weights,
    required this.onAddWeight,
    required this.onDeleteWeight,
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
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
                    child: const Icon(Icons.add,
                        color: AppTheme.accentOrange, size: 18),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (weights.isEmpty)
              _EmptyWeightView(onAddWeight: onAddWeight)
            else ...[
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
                                horizontal: 8, vertical: 4),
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
                    child: const Icon(Icons.monitor_weight,
                        color: AppTheme.accentOrange, size: 32),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'آخر التسجيلات',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              ...weights.take(5).map((w) {
                return Dismissible(
                  key: ValueKey(w.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: AppTheme.errorColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.centerLeft,
                    child: const Icon(Icons.delete,
                        color: Colors.white, size: 20),
                  ),
                  confirmDismiss: (_) async {
                    onDeleteWeight(w);
                    return false;
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.cardColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.circle,
                            size: 6, color: AppTheme.accentOrange),
                        const SizedBox(width: 8),
                        Text(
                          '${Helpers.formatWeight(w.weight)} كجم',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const Spacer(),
                        Text(
                          Helpers.formatDate(w.date),
                          style: const TextStyle(
                              fontSize: 11, color: AppTheme.textSecondary),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              size: 18, color: AppTheme.errorColor),
                          onPressed: () => onDeleteWeight(w),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                              minWidth: 32, minHeight: 32),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
              const Text(
                '💡 اسحب لليسار أو اضغط الأيقونة للحذف',
                style: TextStyle(
                    fontSize: 10, color: AppTheme.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyWeightView extends StatelessWidget {
  final VoidCallback onAddWeight;
  const _EmptyWeightView({required this.onAddWeight});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Icon(Icons.monitor_weight,
              size: 40, color: AppTheme.textSecondary),
          const SizedBox(height: 8),
          const Text('سجل وزنك الأول',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('تابع تطور وزنك',
              style: TextStyle(
                  fontSize: 12, color: AppTheme.textSecondary)),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: onAddWeight,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('سجل وزنك'),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentOrange),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════ ⭐ BMI Card ═══════════════════════

class _BMICard extends StatelessWidget {
  final BMIAnalysis analysis;
  const _BMICard({required this.analysis});

  Color _getColor() {
    switch (analysis.status) {
      case BMIStatus.underweight:
        return AppTheme.primaryColor;
      case BMIStatus.normal:
        return AppTheme.secondaryColor;
      case BMIStatus.overweight:
        return AppTheme.accentOrange;
      case BMIStatus.obese:
        return AppTheme.errorColor;
    }
  }

  String _getEmoji() {
    switch (analysis.status) {
      case BMIStatus.underweight:
        return '⚖️';
      case BMIStatus.normal:
        return '✅';
      case BMIStatus.overweight:
        return '⚠️';
      case BMIStatus.obese:
        return '🚨';
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getColor();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.analytics, color: color),
                const SizedBox(width: 8),
                const Text(
                  'تحليل الوزن (BMI)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // BMI Value
            Row(
              children: [
                Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [color, color.withAlpha(178)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: color.withAlpha(102),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      analysis.bmi.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_getEmoji()} ${analysis.category}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'وزنك الحالي: ${Helpers.formatWeight(analysis.currentWeight)} كجم',
                        style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Ideal Weight Range
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.secondaryColor.withAlpha(26),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: AppTheme.secondaryColor.withAlpha(77)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.straighten,
                      color: AppTheme.secondaryColor, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'الوزن المثالي ليك',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${Helpers.formatWeight(analysis.idealMinWeight)} - ${Helpers.formatWeight(analysis.idealMaxWeight)} كجم',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.secondaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Advice
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withAlpha(26),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(Icons.lightbulb, color: color, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      analysis.advice,
                      style: TextStyle(
                        fontSize: 13,
                        color: color,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════ ⭐ Goal Card ═══════════════════════

class _GoalCard extends StatelessWidget {
  final UserModel user;
  final GoalProgress? goalProgress;
  final double currentWeight;
  final VoidCallback onSetGoal;

  const _GoalCard({
    required this.user,
    required this.goalProgress,
    required this.currentWeight,
    required this.onSetGoal,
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
                const Icon(Icons.flag, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                const Text(
                  'هدفك',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                if (user.targetWeight != null)
                  IconButton(
                    onPressed: onSetGoal,
                    icon: const Icon(Icons.edit,
                        color: AppTheme.primaryColor, size: 20),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (goalProgress == null)
              _NoGoalView(onSetGoal: onSetGoal)
            else
              _GoalProgressView(progress: goalProgress!),
          ],
        ),
      ),
    );
  }
}

class _NoGoalView extends StatelessWidget {
  final VoidCallback onSetGoal;
  const _NoGoalView({required this.onSetGoal});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Text('🎯', style: TextStyle(fontSize: 40)),
          const SizedBox(height: 8),
          const Text(
            'حدد هدفك',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 4),
          const Text(
            'ضع وزن مستهدف وتابع تقدمك',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: onSetGoal,
            icon: const Icon(Icons.flag, size: 18),
            label: const Text('حدد هدف'),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor),
          ),
        ],
      ),
    );
  }
}

class _GoalProgressView extends StatelessWidget {
  final GoalProgress progress;
  const _GoalProgressView({required this.progress});

  @override
  Widget build(BuildContext context) {
    final color = progress.isAchieved
        ? AppTheme.secondaryColor
        : AppTheme.primaryColor;

    return Column(
      children: [
        // Header
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${progress.directionEmoji} ${progress.directionText} الوزن',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${Helpers.formatWeight(progress.targetWeight)} كجم',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
            ),
            if (progress.isAchieved)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle, color: Colors.white, size: 16),
                    SizedBox(width: 4),
                    Text(
                      'تم!',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),

        // Progress Bar
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            children: [
              Container(height: 12, color: AppTheme.cardColor),
              AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                height: 12,
                width: MediaQuery.of(context).size.width *
                    progress.progress *
                    0.75,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, color.withAlpha(178)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: color.withAlpha(102),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Stats
        Row(
          children: [
            Expanded(
              child: _StatItem(
                label: 'البداية',
                value: Helpers.formatWeight(progress.initialWeight),
                color: AppTheme.textSecondary,
              ),
            ),
            Expanded(
              child: _StatItem(
                label: 'الحالي',
                value: Helpers.formatWeight(progress.currentWeight),
                color: AppTheme.accentOrange,
              ),
            ),
            Expanded(
              child: _StatItem(
                label: 'الهدف',
                value: Helpers.formatWeight(progress.targetWeight),
                color: AppTheme.primaryColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Remaining
        if (!progress.isAchieved)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withAlpha(26),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: color.withAlpha(77)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.timer, color: color, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'باقي ${Helpers.formatWeight(progress.remaining)} كجم',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    ),
                    Text(
                      '${(progress.progress * 100).toInt()}%',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ],
                ),
                if (progress.weeksToGoal != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(13),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '⏱️ متوقع توصل خلال ${progress.weeksToGoal} أسبوع',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.secondaryColor.withAlpha(38),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              children: [
                Text('🎉', style: TextStyle(fontSize: 24)),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'مبروك! وصلت لهدفك',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.secondaryColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatItem({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
              fontSize: 11, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 4),
        Text(
          '$value كجم',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
// ═══════════════════════ PRs Card ═══════════════════════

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
                      fontSize: 18, fontWeight: FontWeight.bold),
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
                      width: 44, height: 44,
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
                        child: Text(pr.isNew ? '🏆' : '💪',
                            style: const TextStyle(fontSize: 20)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pr.exerciseName,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${Helpers.formatWeight(pr.maxWeight)} كجم × ${pr.maxWeightReps} reps',
                            style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary),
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