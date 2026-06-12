// 📍 المسار: lib/presentation/Screens/home/widgets/today_workout_card.dart

import 'package:flutter/material.dart';
import '../../../../data/models/workout_plan_model.dart';
import '../../../../core/theme/app_theme.dart';

class TodayWorkoutCard extends StatelessWidget {
  final DayPlan dayPlan;
  final bool isPostponed;
  final VoidCallback onStart;
  final VoidCallback onPostpone;
  final VoidCallback? onCancelPostponement;

  const TodayWorkoutCard({
    super.key,
    required this.dayPlan,
    required this.isPostponed,
    required this.onStart,
    required this.onPostpone,
    this.onCancelPostponement,
  });

  @override
  Widget build(BuildContext context) {
    if (dayPlan.isRestDay) {
      return _RestDayCard();
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withAlpha(77),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Card(
        margin: EdgeInsets.zero,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppTheme.primaryColor.withAlpha(102),
                AppTheme.secondaryColor.withAlpha(102),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ═══════════ Header ═══════════
              Row(
                children: [
                  if (isPostponed) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.accentOrange,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.schedule,
                            color: Colors.white,
                            size: 12,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'مؤجل',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(51),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          '💪',
                          style: TextStyle(fontSize: 14),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isPostponed ? 'تمرين مؤجل' : 'تمرين النهاردة',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  // قائمة الخيارات
                  PopupMenuButton<String>(
                    icon: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(51),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.more_vert,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    color: AppTheme.surfaceColor,
                    onSelected: (value) {
                      if (value == 'postpone') onPostpone();
                      if (value == 'cancel_postpone' &&
                          onCancelPostponement != null) {
                        onCancelPostponement!();
                      }
                    },
                    itemBuilder: (context) => [
                      if (isPostponed)
                        const PopupMenuItem(
                          value: 'cancel_postpone',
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
                        )
                      else
                        const PopupMenuItem(
                          value: 'postpone',
                          child: Row(
                            children: [
                              Icon(
                                Icons.schedule,
                                color: AppTheme.accentOrange,
                                size: 18,
                              ),
                              SizedBox(width: 8),
                              Text('تأجيل التمرين'),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ═══════════ اسم التمرين ═══════════
              Text(
                dayPlan.workoutName,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),

              // ═══════════ معلومات سريعة ═══════════
              Row(
                children: [
                  _InfoBadge(
                    icon: Icons.fitness_center,
                    text: '${dayPlan.exercises.length} تمارين',
                  ),
                  const SizedBox(width: 8),
                  _InfoBadge(
                    icon: Icons.repeat,
                    text: '${dayPlan.totalSets} sets',
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ═══════════ زرار البدء ═══════════
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: onStart,
                  icon: const Icon(
                    Icons.play_arrow_rounded,
                    size: 26,
                  ),
                  label: const Text(
                    'ابدأ التمرين',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppTheme.primaryColor,
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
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
// Info Badge
// ═══════════════════════════════════════════════
class _InfoBadge extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoBadge({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(51),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// Rest Day Card
// ═══════════════════════════════════════════════
class _RestDayCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.purple.withAlpha(77),
              Colors.indigo.withAlpha(77),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(51),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.bedtime,
                size: 36,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'يوم راحة 😴',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'استمتع براحتك واستعد ليوم تاني 💪',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white,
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