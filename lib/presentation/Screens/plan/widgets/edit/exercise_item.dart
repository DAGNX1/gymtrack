import 'package:flutter/material.dart';
import '../../../../../data/models/workout_plan_model.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/Utils/helpers.dart';
import '../../../../../core/Utils/haptic_helper.dart';
import 'info_badge.dart';

class ExerciseItem extends StatelessWidget {
  final int index;
  final PlannedExercise exercise;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const ExerciseItem({
    super.key,
    required this.index,
    required this.exercise,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: ValueKey(exercise.id),
      padding: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
        key: ValueKey('dismissible_${exercise.id}'),
        direction: DismissDirection.endToStart,
        background: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: AppTheme.errorColor,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.centerLeft,
          child: const Row(
            children: [
              Icon(Icons.delete, color: Colors.white, size: 28),
              SizedBox(width: 8),
              Text(
                'حذف',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
        confirmDismiss: (_) async {
          HapticHelper.medium();
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              backgroundColor: AppTheme.surfaceColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Row(
                children: [
                  Icon(Icons.warning_amber, color: AppTheme.errorColor),
                  SizedBox(width: 8),
                  Text('حذف التمرين'),
                ],
              ),
              content: Text(
                'هل تريد حذف "${exercise.exerciseName}"؟',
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
          return confirmed ?? false;
        },
        onDismissed: (_) {
          HapticHelper.success();
          onDelete();
        },
        child: Card(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 4,
            ),
            leading: CircleAvatar(
              backgroundColor: AppTheme.primaryColor.withAlpha(38),
              child: Text(
                '${index + 1}',
                style: const TextStyle(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            title: Text(
              exercise.exerciseName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  exercise.muscleGroup,
                  style: const TextStyle(
                    color: AppTheme.primaryColor,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  children: [
                    InfoBadge(
                      icon: Icons.repeat,
                      text: '${exercise.targetSets} sets',
                    ),
                    InfoBadge(
                      icon: Icons.monitor_weight,
                      text:
                      '${Helpers.formatWeight(exercise.targetWeight)} كجم',
                    ),
                    InfoBadge(
                      icon: Icons.numbers,
                      text: '${exercise.targetReps} reps',
                    ),
                  ],
                ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // زرار التعديل
                IconButton(
                  icon: const Icon(
                    Icons.edit,
                    color: AppTheme.primaryColor,
                    size: 22,
                  ),
                  onPressed: () {
                    HapticHelper.light();
                    onEdit();
                  },
                  tooltip: 'تعديل',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                ),
                // زرار الحذف
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppTheme.errorColor,
                    size: 22,
                  ),
                  onPressed: () async {
                    HapticHelper.medium();
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: AppTheme.surfaceColor,
                        title: const Row(
                          children: [
                            Icon(Icons.warning_amber,
                                color: AppTheme.errorColor),
                            SizedBox(width: 8),
                            Text('حذف التمرين'),
                          ],
                        ),
                        content: Text(
                          'هل تريد حذف "${exercise.exerciseName}"؟',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('إلغاء'),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.errorColor,
                            ),
                            child: const Text('حذف'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true) {
                      HapticHelper.success();
                      onDelete();
                    }
                  },
                  tooltip: 'حذف',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                ),
                // ⭐ Drag Handle
                const Icon(
                  Icons.drag_handle,
                  color: AppTheme.textSecondary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}