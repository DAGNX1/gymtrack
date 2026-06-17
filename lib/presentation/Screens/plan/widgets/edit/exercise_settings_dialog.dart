import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../../../../data/models/workout_plan_model.dart';
import '../../../../../config/theme/app_theme.dart';
import '../../../../../core/utils/helpers.dart';
import '../../../../../core/utils/haptic_helper.dart';

class ExerciseSettingsDialog {
  static const _uuid = Uuid();

  static void show({
    required BuildContext context,
    required String name,
    required String muscle,
    required Function(PlannedExercise) onSave,
    PlannedExercise? editing,
  }) {
    final setsController =
    TextEditingController(text: '${editing?.targetSets ?? 3}');
    final weightController = TextEditingController(
        text: editing != null && editing.targetWeight > 0
            ? Helpers.formatWeight(editing.targetWeight)
            : '');
    final repsController =
    TextEditingController(text: '${editing?.targetReps ?? 12}');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: Text(
          editing != null ? 'تعديل التمرين' : 'إعدادات التمرين',
          style: const TextStyle(fontSize: 18),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withAlpha(26),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.fitness_center,
                        color: AppTheme.primaryColor, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold)),
                          Text(muscle,
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.primaryColor)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: setsController,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'عدد المجموعات (Sets)',
                  prefixIcon: Icon(Icons.repeat),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: weightController,
                keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'الوزن الافتراضي (كجم)',
                  prefixIcon: Icon(Icons.monitor_weight),
                  hintText: 'مثال: 20',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: repsController,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'عدد التكرارات الافتراضي',
                  prefixIcon: Icon(Icons.numbers),
                  hintText: 'مثال: 12',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              HapticHelper.success();
              final sets =
                  int.tryParse(setsController.text) ?? 3;
              final weight =
                  double.tryParse(weightController.text) ?? 0;
              final reps =
                  int.tryParse(repsController.text) ?? 12;

              final exercise = PlannedExercise(
                id: editing?.id ?? _uuid.v4(),
                exerciseName: name,
                muscleGroup: muscle,
                targetSets: sets,
                targetWeight: weight,
                targetReps: reps,
                lastWeight: editing?.lastWeight,
                lastReps: editing?.lastReps,
                lastSetsPerformance: editing?.lastSetsPerformance,
              );

              onSave(exercise);
              Navigator.pop(ctx);
            },
            child: Text(editing != null ? 'حفظ التعديل' : 'إضافة'),
          ),
        ],
      ),
    );
  }
}