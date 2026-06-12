// 📍 المسار: lib/presentation/Screens/plan/widgets/execute/workout_progress_bar.dart

import 'package:flutter/material.dart';
import '../../../../../core/theme/app_theme.dart';

class WorkoutProgressBar extends StatelessWidget {
  final int completed;
  final int total;

  const WorkoutProgressBar({
    super.key,
    required this.completed,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = total > 0 ? (completed / total) : 0.0;
    final percentageText = (percentage * 100).toInt();

    // ألوان حسب التقدم
    final Color progressColor;
    final String emoji;

    if (percentage == 1.0) {
      progressColor = AppTheme.secondaryColor;
      emoji = '🎉';
    } else if (percentage >= 0.75) {
      progressColor = AppTheme.secondaryColor;
      emoji = '🔥';
    } else if (percentage >= 0.5) {
      progressColor = AppTheme.primaryColor;
      emoji = '💪';
    } else if (percentage >= 0.25) {
      progressColor = AppTheme.accentOrange;
      emoji = '⚡';
    } else {
      progressColor = AppTheme.primaryColor;
      emoji = '🚀';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(26),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Emoji + التقدم
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: progressColor.withAlpha(38),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Text(
                      emoji,
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$percentageText%',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: progressColor,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              // العداد
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: '$completed',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: progressColor,
                      ),
                    ),
                    const TextSpan(
                      text: ' / ',
                      style: TextStyle(
                        fontSize: 16,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    TextSpan(
                      text: '$total',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const TextSpan(
                      text: '  ',
                    ),
                    const TextSpan(
                      text: 'sets',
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
          const SizedBox(height: 10),
          // شريط التقدم المحسّن
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              children: [
                // الخلفية
                Container(
                  height: 8,
                  color: AppTheme.cardColor,
                ),
                // التقدم
                AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOutCubic,
                  height: 8,
                  width: MediaQuery.of(context).size.width * percentage,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        progressColor,
                        progressColor.withAlpha(178),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: progressColor.withAlpha(102),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}