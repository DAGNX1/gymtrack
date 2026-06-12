import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../../Providers/auth_provider.dart';
import '../../../../../Providers/custom_exercises_provider.dart';
import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/Utils/haptic_helper.dart';

class AddCustomExerciseDialog {
  static Future<void> show({
    required BuildContext context,
    required Function(String name, String muscle) onAdded,
  }) async {
    final nameController = TextEditingController();
    final notesController = TextEditingController();
    String selectedMuscle = AppConstants.muscleGroups.first;
    bool isLoading = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          backgroundColor: AppTheme.surfaceColor,
          title: const Row(
            children: [
              Icon(Icons.add_circle, color: AppTheme.secondaryColor),
              SizedBox(width: 8),
              Text('تمرين جديد'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  autofocus: true,
                  enabled: !isLoading,
                  decoration: const InputDecoration(
                    labelText: 'اسم التمرين',
                    hintText: 'مثال: عقلة جانبية',
                    prefixIcon: Icon(Icons.fitness_center),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.cardColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedMuscle,
                      isExpanded: true,
                      dropdownColor: AppTheme.surfaceColor,
                      icon: const Icon(Icons.arrow_drop_down,
                          color: AppTheme.primaryColor),
                      items: AppConstants.muscleGroups
                          .map((muscle) => DropdownMenuItem(
                        value: muscle,
                        child: Row(
                          children: [
                            const Icon(
                              Icons.label,
                              size: 16,
                              color: AppTheme.primaryColor,
                            ),
                            const SizedBox(width: 8),
                            Text(muscle),
                          ],
                        ),
                      ))
                          .toList(),
                      onChanged: isLoading
                          ? null
                          : (value) {
                        if (value != null) {
                          HapticHelper.selection();
                          setState(() => selectedMuscle = value);
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: notesController,
                  maxLines: 3,
                  enabled: !isLoading,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظات (اختياري)',
                    hintText: 'مثال: ركز على الفورم البطيء',
                    prefixIcon: Icon(Icons.note),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.accentOrange.withAlpha(26),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline,
                          size: 16, color: AppTheme.accentOrange),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'هتظهر الملاحظات وقت التمرين كتذكير 💡',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.accentOrange,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isLoading
                  ? null
                  : () => Navigator.of(dialogContext).pop(),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: isLoading
                  ? null
                  : () async {
                final name = nameController.text.trim();
                if (name.isEmpty) {
                  HapticHelper.error();
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('أدخل اسم التمرين'),
                      backgroundColor: AppTheme.errorColor,
                    ),
                  );
                  return;
                }

                setState(() => isLoading = true);

                final auth = Provider.of<AuthProvider>(
                    dialogContext,
                    listen: false);
                final provider =
                Provider.of<CustomExercisesProvider>(
                  dialogContext,
                  listen: false,
                );

                final notesText = notesController.text.trim();

                final success = await provider.addExercise(
                  userId: auth.userId!,
                  exerciseName: name,
                  muscleGroup: selectedMuscle,
                  notes: notesText.isEmpty ? null : notesText,
                );

                // اقفل الـ dialog
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }

                // عرض النتيجة
                if (success) {
                  HapticHelper.success();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('✅ تم إضافة "$name"'),
                        backgroundColor: AppTheme.secondaryColor,
                      ),
                    );
                    // نادي callback
                    onAdded(name, selectedMuscle);
                  }
                } else {
                  HapticHelper.error();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('❌ التمرين موجود بالفعل'),
                        backgroundColor: AppTheme.errorColor,
                      ),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.secondaryColor,
              ),
              child: isLoading
                  ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
                  : const Text('إضافة'),
            ),
          ],
        ),
      ),
    );
  }
}