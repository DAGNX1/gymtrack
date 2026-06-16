// 📍 المسار: lib/presentation/Screens/home/widgets/dashboard_tab.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../Providers/auth_provider.dart';
import '../../../../Providers/workout_provider.dart';
import '../../../../Providers/workout_template_provider.dart';
import '../../../../data/models/user_model.dart';
import '../../../../data/models/workout_template_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/Utils/helpers.dart';
import '../../../../core/Utils/haptic_helper.dart';
import '../../../../core/Utils/page_transitions.dart';
import '../../../widgets/loading_skeleton.dart';
import '../../../widgets/sync_status_indicator.dart';
import '../../plan/execute_workout_screen.dart';
import '../../profile/profile_screen.dart';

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

  Color _hexToColor(String hex) {
    final cleanHex = hex.replaceAll('#', '');
    return Color(int.parse('FF$cleanHex', radix: 16));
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
        child: Consumer2<WorkoutProvider, WorkoutTemplateProvider>(
          builder: (context, workout, templateProvider, _) {
            if (workout.isLoading) {
              return const HomeSkeleton();
            }

            final templates = templateProvider.sortedByPriority;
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

                // ═══════════ قوالب التمارين ═══════════
                if (templates.isNotEmpty) ...[
                  Row(
                    children: [
                      const Icon(
                        Icons.flash_on,
                        color: AppTheme.accentOrange,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'ابدأ تمرين',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${templates.length} قالب',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ).animate().fadeIn(delay: 200.ms),
                  const SizedBox(height: 12),

                  // قائمة القوالب (أول 3 بس)
                  ...templates.take(3).toList().asMap().entries.map((entry) {
                    final index = entry.key;
                    final template = entry.value;
                    return _TemplateQuickCard(
                      template: template,
                      color: _hexToColor(template.colorHex),
                      onTap: () {
                        HapticHelper.medium();
                        Navigator.push(
                          context,
                          PageTransitions.slideFromBottom(
                            ExecuteWorkoutScreen(template: template),
                          ),
                        ).then((_) => onReload());
                      },
                    )
                        .animate()
                        .fadeIn(delay: (300 + index * 100).ms)
                        .slideY(begin: 0.2);
                  }),

                  const SizedBox(height: 24),
                ] else ...[
                  // ═══════════ Empty State للقوالب ═══════════
                  _EmptyTemplatesCard()
                      .animate()
                      .fadeIn(delay: 200.ms)
                      .scale(begin: const Offset(0.95, 0.95)),
                  const SizedBox(height: 24),
                ],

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
                  ).animate().fadeIn(delay: 600.ms),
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
                        .fadeIn(delay: (700 + index * 100).ms)
                        .slideX(begin: 0.2);
                  }),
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
// Template Quick Card
// ═══════════════════════════════════════════════
class _TemplateQuickCard extends StatelessWidget {
  final WorkoutTemplate template;
  final Color color;
  final VoidCallback onTap;

  const _TemplateQuickCard({
    required this.template,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: template.isOverdue
              ? AppTheme.accentOrange.withAlpha(102)
              : color.withAlpha(77),
          width: template.isOverdue ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // أيقونة القالب
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      color,
                      color.withAlpha(178),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: color.withAlpha(102),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    template.icon,
                    style: const TextStyle(fontSize: 28),
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // التفاصيل
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            template.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (template.isOverdue)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.accentOrange,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'متأخر',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          template.lastUsedAt != null
                              ? Icons.access_time
                              : Icons.fiber_new,
                          size: 12,
                          color: AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          template.lastUsedAt != null
                              ? template.lastUsedText
                              : 'جديد',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Icon(
                          Icons.fitness_center,
                          size: 12,
                          color: AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${template.exerciseCount} تمارين',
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

              // أيقونة Play
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withAlpha(38),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.play_arrow_rounded,
                  color: color,
                  size: 28,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// Empty Templates Card
// ═══════════════════════════════════════════════
class _EmptyTemplatesCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: 70,
              height: 70,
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
                size: 35,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'مفيش قوالب تمارين لسه',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'روح لـ"التمارين" واعمل قوالب\nزي Push Day, Pull Day, Leg Day 💪',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}