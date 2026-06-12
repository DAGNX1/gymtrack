// 📍 المسار: lib/presentation/Screens/home/widgets/dashboard_tab.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../Providers/auth_provider.dart';
import '../../../../Providers/plan_provider.dart';
import '../../../../Providers/workout_provider.dart';
import '../../../../data/models/user_model.dart';
import '../../../../data/models/workout_plan_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/Utils/helpers.dart';
import '../../../../core/Utils/haptic_helper.dart';
import '../../../../core/Utils/page_transitions.dart';
import '../../../widgets/loading_skeleton.dart';
import '../../../widgets/sync_status_indicator.dart';
import '../../plan/execute_workout_screen.dart';
import '../../profile/profile_screen.dart';
import 'today_workout_card.dart';
import 'postpone_dialog.dart';

class DashboardTab extends StatelessWidget {
  final VoidCallback onReload;

  const DashboardTab({super.key, required this.onReload});

  ImageProvider? _getAvatarImage(UserModel? user) {
    if (user == null) return null;

    if (user.localImagePath != null) {
      final file = File(user.localImagePath!);
      if (file.existsSync()) {
        return FileImage(file);
      }
    }

    if (user.profileImageUrl != null && user.profileImageUrl!.isNotEmpty) {
      return NetworkImage(user.profileImageUrl!);
    }

    return null;
  }

  /// ⭐ عرض BottomSheet لاختيار تمرين
  void _showWorkoutSelector(BuildContext context, PlanProvider plan) {
    HapticHelper.light();

    // فلتر التمارين (شيل أيام الراحة)
    final availableWorkouts = plan.weeklyPlan
        .where((day) => !day.isRestDay && day.exercises.isNotEmpty)
        .toList();

    if (availableWorkouts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ مفيش تمارين في خطتك! روح للخطة وأضف تمارين'),
          backgroundColor: AppTheme.errorColor,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.85,
        minChildSize: 0.4,
        expand: false,
        builder: (context, scrollController) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Drag Handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.textSecondary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // العنوان
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withAlpha(38),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.fitness_center,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'اختار تمرين',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'من خطتك الأسبوعية',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // قائمة التمارين
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: availableWorkouts.length,
                    itemBuilder: (context, index) {
                      final day = availableWorkouts[index];
                      final isToday = day.dayOfWeek == DateTime.now().weekday;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          onTap: () {
                            HapticHelper.medium();
                            Navigator.pop(ctx);
                            Navigator.push(
                              context,
                              PageTransitions.slideFromBottom(
                                ExecuteWorkoutScreen(dayPlan: day),
                              ),
                            ).then((_) => onReload());
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                // أيقونة اليوم
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: isToday
                                          ? [
                                              AppTheme.secondaryColor,
                                              AppTheme.primaryColor,
                                            ]
                                          : [
                                              AppTheme.primaryColor.withAlpha(102),
                                              AppTheme.secondaryColor.withAlpha(102),
                                            ],
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.fitness_center,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 14),

                                // التفاصيل
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              day.workoutName,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (isToday)
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppTheme.secondaryColor,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: const Text(
                                                'النهاردة',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        day.dayName,
                                        style: const TextStyle(
                                          color: AppTheme.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          _MiniBadge(
                                            icon: Icons.fitness_center,
                                            text: '${day.exercises.length} تمارين',
                                          ),
                                          const SizedBox(width: 6),
                                          _MiniBadge(
                                            icon: Icons.repeat,
                                            text: '${day.totalSets} sets',
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                                // سهم
                                const Icon(
                                  Icons.play_circle_filled,
                                  color: AppTheme.primaryColor,
                                  size: 36,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    AppTheme.primaryColor,
                    AppTheme.secondaryColor,
                  ],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.fitness_center,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'GymTrack',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
        leading: Consumer<AuthProvider>(
          builder: (context, auth, _) {
            final user = auth.user;
            final avatarImage = _getAvatarImage(user);

            return IconButton(
              icon: CircleAvatar(
                radius: 16,
                backgroundColor: AppTheme.primaryColor.withAlpha(51),
                backgroundImage: avatarImage,
                child: avatarImage == null
                    ? Text(
                        user?.username.isNotEmpty == true
                            ? user!.username[0].toUpperCase()
                            : '?',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      )
                    : null,
              ),
              tooltip: 'الملف الشخصي',
              onPressed: () {
                HapticHelper.light();
                Navigator.push(
                  context,
                  PageTransitions.slideFromRight(const ProfileScreen()),
                ).then((_) => onReload());
              },
            );
          },
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Center(child: SyncStatusIndicator()),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          HapticHelper.light();
          await Future.delayed(const Duration(milliseconds: 300));
          onReload();
        },
        child: Consumer2<WorkoutProvider, PlanProvider>(
          builder: (context, workout, plan, _) {
            if (workout.isLoading || plan.isLoading) {
              return const HomeSkeleton();
            }

            final todayWorkout =
                plan.getTodayOrPostponedWorkout(workout.workouts);
            final today = DateTime.now().weekday;

            final isPostponed = todayWorkout != null &&
                !todayWorkout.isRestDay &&
                todayWorkout.postponedToDay == today &&
                todayWorkout.dayOfWeek != today;

            final recentWorkouts = workout.workouts.take(5).toList();

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ═══════════ الترحيب ═══════════
                Consumer<AuthProvider>(
                  builder: (context, auth, _) {
                    return Text(
                      'أهلاً ${auth.user?.username ?? 'بطل'} 👋',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ).animate().fadeIn().slideX(begin: 0.2);
                  },
                ),
                const SizedBox(height: 4),
                Text(
                  Helpers.formatDateArabic(DateTime.now()),
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                  ),
                ).animate().fadeIn(delay: 100.ms).slideX(begin: 0.2),
                const SizedBox(height: 24),

                // ═══════════ كارت تمرين اليوم ═══════════
                if (todayWorkout != null) ...[
                  TodayWorkoutCard(
                    dayPlan: todayWorkout,
                    isPostponed: isPostponed,
                    onStart: () {
                      HapticHelper.medium();
                      Navigator.push(
                        context,
                        PageTransitions.slideFromBottom(
                          ExecuteWorkoutScreen(dayPlan: todayWorkout),
                        ),
                      ).then((_) => onReload());
                    },
                    onPostpone: () => PostponeDialog.show(
                        context, todayWorkout, plan, onReload),
                    onCancelPostponement: isPostponed
                        ? () async {
                            HapticHelper.success();
                            final auth = Provider.of<AuthProvider>(
                                context,
                                listen: false);
                            await plan.cancelPostponement(
                                auth.userId!, todayWorkout);
                            onReload();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(
                                const SnackBar(
                                  content: Text('✅ تم إلغاء التأجيل'),
                                  backgroundColor:
                                      AppTheme.secondaryColor,
                                ),
                              );
                            }
                          }
                        : null,
                  )
                      .animate()
                      .fadeIn(delay: 200.ms)
                      .scale(begin: const Offset(0.95, 0.95)),
                  const SizedBox(height: 16),
                ],

                // ⭐ زرار "ابدأ تمرين تاني"
                Card(
                  child: InkWell(
                    onTap: () => _showWorkoutSelector(context, plan),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppTheme.accentOrange,
                                  AppTheme.errorColor,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.flash_on,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'عايز تتمرن؟',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'اختار أي تمرين من خطتك',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor.withAlpha(38),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.arrow_forward,
                              color: AppTheme.primaryColor,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
                    .animate()
                    .fadeIn(delay: 250.ms)
                    .slideY(begin: 0.2),
                const SizedBox(height: 24),

                // ═══════════ آخر التمارين ═══════════
                if (recentWorkouts.isNotEmpty) ...[
                  Row(
                    children: [
                      const Icon(
                        Icons.history,
                        color: AppTheme.primaryColor,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'آخر التمارين',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withAlpha(38),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'آخر ${recentWorkouts.length}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ).animate().fadeIn(delay: 300.ms),
                  const SizedBox(height: 12),

                  ...recentWorkouts.asMap().entries.map((entry) {
                    final index = entry.key;
                    final w = entry.value;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppTheme.primaryColor.withAlpha(102),
                                AppTheme.secondaryColor.withAlpha(102),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.fitness_center,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        title: Text(
                          w.workoutName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_today,
                                size: 12,
                                color: AppTheme.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                Helpers.formatDate(w.date),
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Icon(
                                Icons.repeat,
                                size: 12,
                                color: AppTheme.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${w.totalSets} sets',
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                        .animate()
                        .fadeIn(delay: (400 + index * 100).ms)
                        .slideX(begin: 0.2);
                  }),
                ] else ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        children: [
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  AppTheme.primaryColor.withAlpha(77),
                                  AppTheme.secondaryColor.withAlpha(77),
                                ],
                              ),
                            ),
                            child: const Icon(
                              Icons.fitness_center,
                              size: 40,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'ابدأ رحلتك معانا',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'سجل أول تمرين ليك وابدأ في\nتتبع تطورك في الجيم 💪',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                              height: 1.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                      .animate()
                      .fadeIn(delay: 300.ms)
                      .scale(begin: const Offset(0.95, 0.95)),
                ],

                const SizedBox(height: 32),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// Mini Badge
// ═══════════════════════════════════════════════
class _MiniBadge extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MiniBadge({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: AppTheme.textSecondary),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 10,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}