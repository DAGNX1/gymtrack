// 📍 المسار: lib/presentation/Screens/plan/widgets/execute/set_row.dart

import 'package:flutter/material.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/Utils/haptic_helper.dart';

class LiveSet {
  final int setNumber;
  double weight;
  int reps;
  bool isCompleted;

  LiveSet({
    required this.setNumber,
    required this.weight,
    required this.reps,
    this.isCompleted = false,
  });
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
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: set.isCompleted
            ? AppTheme.secondaryColor.withAlpha(26)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        border: set.isCompleted
            ? Border.all(
          color: AppTheme.secondaryColor.withAlpha(77),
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
                gradient: set.isCompleted
                    ? const LinearGradient(
                  colors: [
                    AppTheme.secondaryColor,
                    AppTheme.primaryColor,
                  ],
                )
                    : null,
                color: set.isCompleted ? null : AppTheme.cardColor,
                shape: BoxShape.circle,
                boxShadow: set.isCompleted
                    ? [
                  BoxShadow(
                    color: AppTheme.secondaryColor.withAlpha(102),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
                    : null,
              ),
              child: Center(
                child: Text(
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
                    color: set.isCompleted
                        ? AppTheme.secondaryColor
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
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: AppTheme.primaryColor.withAlpha(77),
                        width: 1,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: AppTheme.primaryColor,
                        width: 2,
                      ),
                    ),
                    filled: true,
                    fillColor: set.isCompleted
                        ? AppTheme.secondaryColor.withAlpha(26)
                        : AppTheme.backgroundColor,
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
                    color: set.isCompleted
                        ? AppTheme.secondaryColor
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
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: AppTheme.primaryColor.withAlpha(77),
                        width: 1,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: AppTheme.primaryColor,
                        width: 2,
                      ),
                    ),
                    filled: true,
                    fillColor: set.isCompleted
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
                  gradient: set.isCompleted
                      ? const LinearGradient(
                    colors: [
                      AppTheme.secondaryColor,
                      AppTheme.primaryColor,
                    ],
                  )
                      : null,
                  color: set.isCompleted ? null : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: set.isCompleted
                        ? AppTheme.secondaryColor
                        : AppTheme.textSecondary.withAlpha(128),
                    width: 2,
                  ),
                  boxShadow: set.isCompleted
                      ? [
                    BoxShadow(
                      color: AppTheme.secondaryColor.withAlpha(102),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                      : null,
                ),
                child: set.isCompleted
                    ? const Icon(
                  Icons.check,
                  color: Colors.white,
                  size: 22,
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