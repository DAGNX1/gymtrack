// 📍 المسار: lib/presentation/Screens/workouts/create_template_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:uuid/uuid.dart';
import '../../../Providers/auth_provider.dart';
import '../../../Providers/workout_template_provider.dart';
import '../../../data/models/workout_template_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/Utils/haptic_helper.dart';
import '../../widgets/empty_state.dart';
import '../plan/widgets/edit/exercise_settings_dialog.dart';
import '../plan/widgets/edit/select_exercise_sheet.dart';

class CreateTemplateScreen extends StatefulWidget {
  final WorkoutTemplate? template; // null = إنشاء جديد، not null = تعديل

  const CreateTemplateScreen({super.key, this.template});

  @override
  State<CreateTemplateScreen> createState() => _CreateTemplateScreenState();
}

class _CreateTemplateScreenState extends State<CreateTemplateScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  late String _selectedColor;
  late String _selectedIcon;
  late List<TemplateExercise> _exercises;
  bool _hasChanges = false;
  bool _isSaving = false;

  static const _uuid = Uuid();
  bool get _isEditing => widget.template != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.template?.name ?? '',
    );
    _descController = TextEditingController(
      text: widget.template?.description ?? '',
    );
    _selectedColor = widget.template?.colorHex ?? '#1E88E5';
    _selectedIcon = widget.template?.icon ?? '💪';
    _exercises = List.from(widget.template?.exercises ?? []);

    _nameController.addListener(_onChanged);
    _descController.addListener(_onChanged);
  }

  @override
  void dispose() {
    _nameController.removeListener(_onChanged);
    _descController.removeListener(_onChanged);
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (!_hasChanges && mounted) {
      setState(() => _hasChanges = true);
    }
  }

  Color _hexToColor(String hex) {
    final cleanHex = hex.replaceAll('#', '');
    return Color(int.parse('FF$cleanHex', radix: 16));
  }

  void _selectColor(String hex) {
    HapticHelper.selection();
    setState(() {
      _selectedColor = hex;
      _hasChanges = true;
    });
  }

  void _selectIcon(String icon) {
    HapticHelper.selection();
    setState(() {
      _selectedIcon = icon;
      _hasChanges = true;
    });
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
          onSave: (plannedEx) {
            setState(() {
              _exercises.add(TemplateExercise(
                id: _uuid.v4(),
                exerciseName: plannedEx.exerciseName,
                muscleGroup: plannedEx.muscleGroup,
                targetSets: plannedEx.targetSets,
                targetWeight: plannedEx.targetWeight,
                targetReps: plannedEx.targetReps,
              ));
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

    // إنشاء PlannedExercise للتوافق مع ExerciseSettingsDialog
    final plannedEx = PlannedExerciseAdapter.fromTemplate(exercise);

    ExerciseSettingsDialog.show(
      context: context,
      name: exercise.exerciseName,
      muscle: exercise.muscleGroup,
      editing: plannedEx,
      onSave: (updated) {
        setState(() {
          _exercises[index] = TemplateExercise(
            id: exercise.id,
            exerciseName: updated.exerciseName,
            muscleGroup: updated.muscleGroup,
            targetSets: updated.targetSets,
            targetWeight: updated.targetWeight,
            targetReps: updated.targetReps,
            lastWeight: exercise.lastWeight,
            lastReps: exercise.lastReps,
            lastSetsPerformance: exercise.lastSetsPerformance,
          );
          _hasChanges = true;
        });
      },
    );
  }

  Future<void> _deleteExercise(int index) async {
    HapticHelper.medium();
    final exercise = _exercises[index];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: const Text('حذف التمرين'),
        content: Text('هل تريد حذف "${exercise.exerciseName}"؟'),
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
      setState(() {
        _exercises.removeAt(index);
        _hasChanges = true;
      });
    }
  }

  void _reorderExercise(int oldIndex, int newIndex) {
    HapticHelper.selection();
    setState(() {
      if (newIndex > oldIndex) newIndex -= 1;
      final exercise = _exercises.removeAt(oldIndex);
      _exercises.insert(newIndex, exercise);
      _hasChanges = true;
    });
  }

  Future<void> _save() async {
    if (_nameController.text.trim().isEmpty) {
      HapticHelper.error();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('أدخل اسم القالب'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    if (_exercises.isEmpty) {
      HapticHelper.error();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('أضف تمرين واحد على الأقل'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final provider =
    Provider.of<WorkoutTemplateProvider>(context, listen: false);

    bool success;

    if (_isEditing) {
      success = await provider.updateTemplate(
        templateId: widget.template!.id,
        name: _nameController.text.trim(),
        description: _descController.text.trim(),
        colorHex: _selectedColor,
        icon: _selectedIcon,
        exercises: _exercises,
      );
    } else {
      success = await provider.createTemplate(
        userId: auth.userId!,
        name: _nameController.text.trim(),
        description: _descController.text.trim().isEmpty
            ? null
            : _descController.text.trim(),
        colorHex: _selectedColor,
        icon: _selectedIcon,
        exercises: _exercises,
      );
    }

    if (mounted) {
      setState(() => _isSaving = false);

      if (success) {
        HapticHelper.success();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing
                ? '✅ تم تعديل القالب'
                : '✅ تم إنشاء القالب بنجاح'),
            backgroundColor: AppTheme.secondaryColor,
          ),
        );
        Navigator.pop(context, true);
      } else {
        HapticHelper.error();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing
                ? '❌ فشل التعديل'
                : '❌ اسم القالب موجود بالفعل'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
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
        content: const Text('فيه تغييرات لسه ما اتحفظتش. عايز تخرج؟'),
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
      await _save();
      return false;
    }
    return result == 'discard';
  }

  @override
  Widget build(BuildContext context) {
    final color = _hexToColor(_selectedColor);

    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldPop = await _confirmExit();
        if (shouldPop && mounted) Navigator.pop(context);
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          title: Text(_isEditing ? 'تعديل القالب' : 'قالب جديد'),
          actions: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: TextButton.icon(
                onPressed: _isSaving ? null : _save,
                icon: _isSaving
                    ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.secondaryColor,
                  ),
                )
                    : const Icon(
                  Icons.save,
                  color: AppTheme.secondaryColor,
                ),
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
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ═══════════ Preview ═══════════
            _TemplatePreview(
              name: _nameController.text.trim().isEmpty
                  ? 'اسم القالب'
                  : _nameController.text.trim(),
              icon: _selectedIcon,
              color: color,
              exerciseCount: _exercises.length,
            ).animate().fadeIn().scale(begin: const Offset(0.95, 0.95)),
            const SizedBox(height: 20),

            // ═══════════ اسم القالب ═══════════
            _SectionTitle(
              icon: Icons.label,
              title: 'اسم القالب',
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                hintText: 'مثال: Push Day',
                prefixIcon: Icon(Icons.fitness_center),
              ),
            ),
            const SizedBox(height: 16),

            // ═══════════ الوصف ═══════════
            _SectionTitle(
              icon: Icons.description,
              title: 'وصف (اختياري)',
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _descController,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'مثال: صدر + كتف + تراي',
                prefixIcon: Icon(Icons.note),
              ),
            ),
            const SizedBox(height: 24),

            // ═══════════ اختيار الأيقونة ═══════════
            _SectionTitle(
              icon: Icons.emoji_emotions,
              title: 'اختار أيقونة',
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.cardColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: TemplateIcons.available.map((icon) {
                  final isSelected = _selectedIcon == icon;
                  return GestureDetector(
                    onTap: () => _selectIcon(icon),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? color.withAlpha(51)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color:
                          isSelected ? color : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          icon,
                          style: const TextStyle(fontSize: 24),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 24),

            // ═══════════ اختيار اللون ═══════════
            _SectionTitle(
              icon: Icons.palette,
              title: 'اختار لون',
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.cardColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: TemplateColors.available.map((option) {
                  final isSelected = _selectedColor == option.hex;
                  final optionColor = _hexToColor(option.hex);

                  return GestureDetector(
                    onTap: () => _selectColor(option.hex),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: optionColor,
                        shape: BoxShape.circle,
                        border: isSelected
                            ? Border.all(
                          color: Colors.white,
                          width: 3,
                        )
                            : null,
                        boxShadow: isSelected
                            ? [
                          BoxShadow(
                            color: optionColor.withAlpha(150),
                            blurRadius: 12,
                            spreadRadius: 2,
                          ),
                        ]
                            : null,
                      ),
                      child: isSelected
                          ? const Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 22,
                      )
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 24),

            // ═══════════ التمارين ═══════════
            Row(
              children: [
                Icon(
                  Icons.fitness_center,
                  color: color,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  'التمارين (${_exercises.length})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                if (_exercises.length > 1)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: color.withAlpha(38),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.drag_indicator,
                          size: 14,
                          color: color,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'اسحب للترتيب',
                          style: TextStyle(
                            fontSize: 10,
                            color: color,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // قائمة التمارين
            if (_exercises.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: EmptyState(
                  icon: Icons.fitness_center,
                  title: 'مفيش تمارين',
                  message: 'اضغط "+" تحت عشان تضيف تمارين للقالب',
                  iconColor: color,
                  actionLabel: 'إضافة تمرين',
                  onAction: _addExercise,
                ),
              )
            else
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _exercises.length,
                onReorder: _reorderExercise,
                itemBuilder: (context, index) {
                  final exercise = _exercises[index];
                  return _ExerciseTile(
                    key: ValueKey(exercise.id),
                    exercise: exercise,
                    index: index,
                    color: color,
                    onEdit: () => _editExercise(index),
                    onDelete: () => _deleteExercise(index),
                  );
                },
              ),

            const SizedBox(height: 100),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _addExercise,
          icon: const Icon(Icons.add),
          label: const Text('إضافة تمرين'),
          backgroundColor: color,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// Section Title
// ═══════════════════════════════════════════════
class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;

  const _SectionTitle({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.primaryColor, size: 18),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════
// Template Preview
// ═══════════════════════════════════════════════
class _TemplatePreview extends StatelessWidget {
  final String name;
  final String icon;
  final Color color;
  final int exerciseCount;

  const _TemplatePreview({
    required this.name,
    required this.icon,
    required this.color,
    required this.exerciseCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withAlpha(51),
            color.withAlpha(102),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withAlpha(77), width: 2),
      ),
      child: Row(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color, color.withAlpha(178)],
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: color.withAlpha(102),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Text(
                icon,
                style: const TextStyle(fontSize: 36),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '$exerciseCount تمارين',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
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

// ═══════════════════════════════════════════════
// Exercise Tile
// ═══════════════════════════════════════════════
class _ExerciseTile extends StatelessWidget {
  final TemplateExercise exercise;
  final int index;
  final Color color;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ExerciseTile({
    super.key,
    required this.exercise,
    required this.index,
    required this.color,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      key: ValueKey(exercise.id),
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withAlpha(51),
          child: Text(
            '${index + 1}',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          exercise.exerciseName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: color.withAlpha(38),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  exercise.muscleGroup,
                  style: TextStyle(
                    fontSize: 10,
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${exercise.targetSets} sets',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '× ${exercise.targetReps} reps',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '@ ${exercise.targetWeight} كجم',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(Icons.edit, color: color, size: 20),
              onPressed: onEdit,
              tooltip: 'تعديل',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(
                minWidth: 36,
                minHeight: 36,
              ),
            ),
            IconButton(
              icon: const Icon(
                Icons.delete_outline,
                color: AppTheme.errorColor,
                size: 20,
              ),
              onPressed: onDelete,
              tooltip: 'حذف',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(
                minWidth: 36,
                minHeight: 36,
              ),
            ),
            const Icon(
              Icons.drag_handle,
              color: AppTheme.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// Adapter للتوافق مع PlannedExercise
// ═══════════════════════════════════════════════
class PlannedExerciseAdapter {
  static dynamic fromTemplate(TemplateExercise template) {
    // إنشاء PlannedExercise للتوافق مع ExerciseSettingsDialog
    return _PlannedExerciseTemp(
      id: template.id,
      exerciseName: template.exerciseName,
      muscleGroup: template.muscleGroup,
      targetSets: template.targetSets,
      targetWeight: template.targetWeight,
      targetReps: template.targetReps,
    );
  }
}

class _PlannedExerciseTemp {
  final String id;
  final String exerciseName;
  final String muscleGroup;
  final int targetSets;
  final double targetWeight;
  final int targetReps;

  _PlannedExerciseTemp({
    required this.id,
    required this.exerciseName,
    required this.muscleGroup,
    required this.targetSets,
    required this.targetWeight,
    required this.targetReps,
  });

  String get exerciseNameValue => exerciseName;
  String get muscleGroupValue => muscleGroup;
}