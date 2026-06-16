// 📍 المسار: lib/presentation/Screens/plan/widgets/execute/set_row.dart

import 'package:flutter/material.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/Utils/haptic_helper.dart';

class LiveSet {
  final int setNumber;
  double weight;
  int reps;
  bool isCompleted;
  double? previousWeight; // ⭐ الوزن السابق للمقارنة

  LiveSet({
    required this.setNumber,
    required this.weight,
    required this.reps,
    this.isCompleted = false,
    this.previousWeight,
  });

  /// ⭐ هل ده PR؟ (أعلى من آخر مرة)
  bool get isPR =>
      isCompleted &&
          previousWeight != null &&
          previousWeight! > 0 &&
          weight > previousWeight!;
}

class SetRow extends StatelessWidget {
  final LiveSet set;
  final TextEditingController weightController;
  final TextEditingController repsController;
  final VoidCallback onToggle;

  const SetRow({
    super.key,
    required this.set,
    required this.weightController,
    required this.repsController,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    // ⭐ لون مختلف لو PR
    final Color rowColor;
    if (set.isPR) {
      rowColor = AppTheme.secondaryColor; // أخضر = PR!
    } else if (set.isCompleted) {
      rowColor = AppTheme.primaryColor; // أزرق = مكتمل
    } else {
      rowColor = Colors.transparent;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: set.isPR
            ? AppTheme.secondaryColor.withAlpha(38)
            : set.isCompleted
            ? AppTheme.primaryColor.withAlpha(13)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        border: set.isPR
            ? Border.all(
          color: AppTheme.secondaryColor.withAlpha(128),
          width: 2,
        )
            : set.isCompleted
            ? Border.all(
          color: AppTheme.primaryColor.withAlpha(51),
          width: 1,
        )
            : null,
      ),
      child: Row(
        children: [
          // ═══════════ Set Number ═══════════
          SizedBox(
            width: 40,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: set.isPR
                    ? const LinearGradient(
                  colors: [
                    AppTheme.secondaryColor,
                    Colors.teal,
                  ],
                )
                    : set.isCompleted
                    ? const LinearGradient(
                  colors: [
                    AppTheme.primaryColor,
                    AppTheme.secondaryColor,
                  ],
                )
                    : null,
                color: set.isCompleted ? null : AppTheme.cardColor,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: set.isPR
                    ? const Text('🏆', style: TextStyle(fontSize: 14))
                    : Text(
                  '${set.setNumber}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: set.isCompleted
                        ? Colors.white
                        : AppTheme.textPrimary,
                  ),
                ),
              ),
            ),
          ),

          // ═══════════ Weight Input ═══════════
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: SizedBox(
                height: 44,
                child: TextField(
                  controller: weightController,
                  keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.center,
                  enabled: !set.isCompleted,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: set.isPR
                        ? AppTheme.secondaryColor
                        : set.isCompleted
                        ? AppTheme.primaryColor
                        : AppTheme.textPrimary,
                  ),
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: set.isPR
                        ? AppTheme.secondaryColor.withAlpha(26)
                        : AppTheme.backgroundColor,
                    // ⭐ عرض الوزن السابق كـ hint
                    hintText: set.previousWeight != null &&
                        set.previousWeight! > 0
                        ? '${set.previousWeight}'
                        : null,
                    hintStyle: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary.withAlpha(128),
                    ),
                  ),
                  onChanged: (value) {
                    final parsed = double.tryParse(value);
                    if (parsed != null) set.weight = parsed;
                  },
                ),
              ),
            ),
          ),

          // ═══════════ Reps Input ═══════════
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: SizedBox(
                height: 44,
                child: TextField(
                  controller: repsController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  enabled: !set.isCompleted,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: set.isPR
                        ? AppTheme.secondaryColor
                        : set.isCompleted
                        ? AppTheme.primaryColor
                        : AppTheme.textPrimary,
                  ),
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: set.isPR
                        ? AppTheme.secondaryColor.withAlpha(26)
                        : AppTheme.backgroundColor,
                  ),
                  onChanged: (value) {
                    final parsed = int.tryParse(value);
                    if (parsed != null) set.reps = parsed;
                  },
                ),
              ),
            ),
          ),

          // ═══════════ Check Button ═══════════
          SizedBox(
            width: 50,
            child: GestureDetector(
              onTap: () {
                if (!set.isCompleted) {
                  HapticHelper.success();
                } else {
                  HapticHelper.light();
                }
                onToggle();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  gradient: set.isPR
                      ? const LinearGradient(
                    colors: [
                      AppTheme.secondaryColor,
                      Colors.teal,
                    ],
                  )
                      : set.isCompleted
                      ? const LinearGradient(
                    colors: [
                      AppTheme.primaryColor,
                      AppTheme.secondaryColor,
                    ],
                  )
                      : null,
                  color: set.isCompleted ? null : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: set.isPR
                        ? AppTheme.secondaryColor
                        : set.isCompleted
                        ? AppTheme.primaryColor
                        : AppTheme.textSecondary.withAlpha(128),
                    width: 2,
                  ),
                ),
                child: set.isCompleted
                    ? Icon(
                  set.isPR ? Icons.emoji_events : Icons.check,
                  color: Colors.white,
                  size: set.isPR ? 20 : 22,
                )
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}