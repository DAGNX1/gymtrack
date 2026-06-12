import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../data/models/workout_plan_model.dart';
import '../../../Providers/auth_provider.dart';
import '../../../Providers/plan_provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/Utils/haptic_helper.dart';
import '../../widgets/empty_state.dart';
import 'widgets/edit/exercise_item.dart';
import 'widgets/edit/exercise_settings_dialog.dart';
import 'widgets/edit/select_exercise_sheet.dart';

class EditDayPlanScreen extends StatefulWidget {
  final DayPlan dayPlan;

  const EditDayPlanScreen({super.key, required this.dayPlan});

  @override
  State<EditDayPlanScreen> createState() => _EditDayPlanScreenState();
}

class _EditDayPlanScreenState extends State<EditDayPlanScreen> {
  late final TextEditingController _workoutNameController;
  late bool _isRestDay;
  late List<PlannedExercise> _exercises;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _workoutNameController =
        TextEditingController(text: widget.dayPlan.workoutName);
    _isRestDay = widget.dayPlan.isRestDay;
    _exercises = List.from(widget.dayPlan.exercises);

    _workoutNameController.addListener(_onChanged);
  }

  @override
  void dispose() {
    _workoutNameController.removeListener(_onChanged);
    _workoutNameController.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (!_hasChanges && mounted) {
      setState(() => _hasChanges = true);
    }
  }

  void _addExercise() {
    HapticHelper.light();
    showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SelectExerciseSheet(
        onSelect: (name, muscle) {
          HapticHelper.selection();
          Navigator.pop(context, {'name': name, 'muscle': muscle});
        },
      ),
    ).then((result) {
      if (result != null && mounted) {
        ExerciseSettingsDialog.show(
          context: context,
          name: result['name']!,
          muscle: result['muscle']!,
          onSave: (exercise) {
            setState(() {
              _exercises.add(exercise);
              _hasChanges = true;
            });
          },
        );
      }
    });
  }

  void _editExercise(int index) {
    HapticHelper.light();
    final exercise = _exercises[index];
    ExerciseSettingsDialog.show(
      context: context,
      name: exercise.exerciseName,
      muscle: exercise.muscleGroup,
      editing: exercise,
      onSave: (updated) {
        setState(() {
          _exercises[index] = updated;
          _hasChanges = true;
        });
      },
    );
  }

  /// ⭐ حذف تمرين مع تأكيد
  Future<void> _deleteExercise(int index) async {
    HapticHelper.medium();
    final exercise = _exercises[index];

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
          'هل تريد حذف "${exercise.exerciseName}" من الخطة؟',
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

    if (confirmed == true && mounted) {
      HapticHelper.success();
      setState(() {
        _exercises.removeAt(index);
        _hasChanges = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('🗑️ تم حذف "${exercise.exerciseName}"'),
          backgroundColor: AppTheme.errorColor,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  /// ⭐ إعادة ترتيب التمارين
  void _reorderExercise(int oldIndex, int newIndex) {
    HapticHelper.selection();
    setState(() {
      if (newIndex > oldIndex) {
        newIndex -= 1;
      }
      final exercise = _exercises.removeAt(oldIndex);
      _exercises.insert(newIndex, exercise);
      _hasChanges = true;
    });
  }

  Future<void> _saveAndExit() async {
    if (!_isRestDay && _workoutNameController.text.trim().isEmpty) {
      HapticHelper.error();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل اسم اليوم')),
      );
      return;
    }

    HapticHelper.success();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final planProvider = Provider.of<PlanProvider>(context, listen: false);

    final updatedPlan = widget.dayPlan.copyWith(
      workoutName: _isRestDay
          ? 'راحة'
          : (_workoutNameController.text.trim().isEmpty
          ? widget.dayPlan.dayName
          : _workoutNameController.text.trim()),
      isRestDay: _isRestDay,
      exercises: _isRestDay ? [] : _exercises,
    );

    await planProvider.saveDayPlan(auth.userId!, updatedPlan);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ تم حفظ الخطة بنجاح'),
          backgroundColor: AppTheme.secondaryColor,
          duration: Duration(seconds: 2),
        ),
      );
      Navigator.pop(context, true);
    }
  }

  Future<bool> _confirmExit() async {
    if (!_hasChanges) return true;
    HapticHelper.medium();

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: const Row(
          children: [
            Icon(Icons.warning_amber, color: AppTheme.accentOrange),
            SizedBox(width: 8),
            Text('تغييرات غير محفوظة'),
          ],
        ),
        content: const Text(
            'في تعديلات لسه ما اتحفظتش. عايز تخرج بدون حفظ؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'cancel'),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'discard'),
            child: const Text(
              'خروج بدون حفظ',
              style: TextStyle(color: AppTheme.errorColor),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, 'save'),
            child: const Text('احفظ واخرج'),
          ),
        ],
      ),
    );

    if (result == 'save') {
      await _saveAndExit();
      return false;
    }
    return result == 'discard';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _confirmExit();
        if (shouldPop && mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.dayPlan.dayName),
          actions: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: TextButton.icon(
                onPressed: _saveAndExit,
                icon: const Icon(Icons.save,
                    color: AppTheme.secondaryColor, size: 20),
                label: const Text(
                  'حفظ',
                  style: TextStyle(
                    color: AppTheme.secondaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            // المحتوى الثابت (Toggle + اسم اليوم)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Card(
                    child: SwitchListTile(
                      title: const Text(
                        'يوم راحة',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Text('فعّله لو ده يوم راحة'),
                      value: _isRestDay,
                      onChanged: (value) {
                        HapticHelper.selection();
                        setState(() {
                          _isRestDay = value;
                          _hasChanges = true;
                        });
                      },
                      activeColor: AppTheme.primaryColor,
                      secondary: Icon(
                        _isRestDay ? Icons.bedtime : Icons.fitness_center,
                        color: _isRestDay
                            ? AppTheme.textSecondary
                            : AppTheme.primaryColor,
                      ),
                    ),
                  ).animate().fadeIn().slideY(begin: -0.2),
                  const SizedBox(height: 16),

                  if (!_isRestDay) ...[
                    TextField(
                      controller: _workoutNameController,
                      decoration: InputDecoration(
                        labelText: 'اسم اليوم',
                        hintText: 'مثال: يوم صدر وتراي',
                        prefixIcon: const Icon(Icons.edit),
                        suffixIcon: PopupMenuButton<String>(
                          icon: const Icon(Icons.arrow_drop_down),
                          onSelected: (value) {
                            HapticHelper.selection();
                            _workoutNameController.text = value;
                          },
                          itemBuilder: (context) =>
                              AppConstants.quickDayNames
                                  .map((e) => PopupMenuItem(
                                  value: e, child: Text(e)))
                                  .toList(),
                        ),
                      ),
                    ).animate().fadeIn(delay: 100.ms),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        const Icon(Icons.fitness_center,
                            color: AppTheme.primaryColor, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'التمارين (${_exercises.length})',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        // ⭐ زرار إعادة الترتيب
                        if (_exercises.length > 1)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor.withAlpha(38),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.drag_indicator,
                                  size: 14,
                                  color: AppTheme.primaryColor,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'اسحب للترتيب',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: AppTheme.primaryColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ).animate().fadeIn(delay: 200.ms),
                  ],
                ],
              ),
            ),

            // قائمة التمارين (Scrollable + Reorderable)
            if (!_isRestDay)
              Expanded(
                child: _exercises.isEmpty
                    ? EmptyState(
                  icon: Icons.fitness_center,
                  title: 'مفيش تمارين لسه',
                  message: 'اضغط زر "+" تحت عشان تبدأ تضيف تمارين',
                  iconColor: AppTheme.primaryColor,
                  actionLabel: 'إضافة تمرين',
                  onAction: _addExercise,
                )
                    : ReorderableListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  itemCount: _exercises.length,
                  onReorder: _reorderExercise,
                  itemBuilder: (context, index) {
                    return ExerciseItem(
                      key: ValueKey(_exercises[index].id),
                      index: index,
                      exercise: _exercises[index],
                      onEdit: () => _editExercise(index),
                      onDelete: () => _deleteExercise(index),
                    );
                  },
                ),
              ),

            const SizedBox(height: 80),
          ],
        ),
        floatingActionButton: !_isRestDay
            ? FloatingActionButton.extended(
          onPressed: _addExercise,
          icon: const Icon(Icons.add),
          label: const Text('إضافة تمرين'),
          backgroundColor: AppTheme.primaryColor,
        )
            : null,
      ),
    );
  }
}