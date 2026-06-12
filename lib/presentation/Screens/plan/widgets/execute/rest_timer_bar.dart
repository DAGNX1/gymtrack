// 📍 المسار: lib/presentation/Screens/plan/widgets/execute/rest_timer_bar.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../../core/theme/app_theme.dart';

class RestTimerBar extends StatelessWidget {
  final int seconds;
  final VoidCallback onAddTime;
  final VoidCallback onStop;

  const RestTimerBar({
    super.key,
    required this.seconds,
    required this.onAddTime,
    required this.onStop,
  });

  Color _getTimerColor() {
    if (seconds <= 5) return AppTheme.errorColor;
    if (seconds <= 15) return AppTheme.accentOrange;
    return AppTheme.secondaryColor;
  }

  @override
  Widget build(BuildContext context) {
    final color = _getTimerColor();
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withAlpha(204),
            color,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withAlpha(102),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // أيقونة الـ Timer
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(51),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.timer,
              color: Colors.white,
              size: 24,
            ),
          )
              .animate(
            onPlay: (controller) => controller.repeat(),
          )
              .scale(
            duration: 1000.ms,
            begin: const Offset(1, 1),
            end: const Offset(1.1, 1.1),
          )
              .then()
              .scale(
            duration: 1000.ms,
            begin: const Offset(1.1, 1.1),
            end: const Offset(1, 1),
          ),
          const SizedBox(width: 12),

          // النص والوقت
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '⏱️ وقت الراحة',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                        fontFeatures: [
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ).animate(
                      target: seconds <= 5 ? 1 : 0,
                    ).shake(duration: 300.ms, hz: 3),
                  ],
                ),
              ],
            ),
          ),

          // زرار +15s
          _TimerButton(
            icon: Icons.add,
            label: '+15',
            onTap: onAddTime,
          ),
          const SizedBox(width: 8),

          // زرار Skip
          _TimerButton(
            icon: Icons.skip_next,
            label: 'تخطي',
            onTap: onStop,
            isPrimary: true,
          ),
        ],
      ),
    );
  }
}

class _TimerButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;

  const _TimerButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: isPrimary
              ? Colors.white
              : Colors.white.withAlpha(51),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isPrimary ? AppTheme.errorColor : Colors.white,
              size: 18,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: isPrimary ? AppTheme.errorColor : Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}