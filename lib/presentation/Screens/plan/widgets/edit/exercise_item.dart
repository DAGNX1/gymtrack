import 'package:flutter/material.dart';
import '../../../../../data/models/workout_plan_model.dart';
import '../../../../../config/theme/app_theme.dart';
import '../../../../../core/utils/helpers.dart';
import '../../../../../core/utils/haptic_helper.dart';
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
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
              horizontal: 12, vertical: 4),
          leading: CircleAvatar(
            backgroundColor: AppTheme.primaryColor.withAlpha(38),
            child: Text(
              '${index + 1}',
              style: const TextStyle(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.bold),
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
                    color: AppTheme.primaryColor, fontSize: 11),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                children: [
                  InfoBadge(
                      icon: Icons.repeat,
                      text: '${exercise.targetSets} sets'),
                  InfoBadge(
                      icon: Icons.monitor_weight,
                      text:
                      '${Helpers.formatWeight(exercise.targetWeight)} كجم'),
                  InfoBadge(
                      icon: Icons.numbers,
                      text: '${exercise.targetReps} reps'),
                ],
              ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit,
                    color: AppTheme.primaryColor, size: 22),
                onPressed: () {
                  HapticHelper.light();
                  onEdit();
                },
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                    minWidth: 36, minHeight: 36),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline,
                    color: AppTheme.errorColor, size: 22),
                onPressed: onDelete,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                    minWidth: 36, minHeight: 36),
              ),
              const Icon(Icons.drag_handle,
                  color: AppTheme.textSecondary, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}