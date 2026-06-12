import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../Providers/auth_provider.dart';
import '../../../Providers/custom_exercises_provider.dart';
import '../../../data/models/custom_exercise_model.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/Utils/haptic_helper.dart';
import '../../widgets/empty_state.dart';
import '../plan/widgets/edit/add_custom_exercise_dialog.dart';

class ManageExercisesScreen extends StatefulWidget {
  const ManageExercisesScreen({super.key});

  @override
  State<ManageExercisesScreen> createState() =>
      _ManageExercisesScreenState();
}

class _ManageExercisesScreenState extends State<ManageExercisesScreen> {
  String? _selectedMuscle;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _addNewExercise() {
    HapticHelper.light();
    AddCustomExerciseDialog.show(
      context: context,
      onAdded: (name, muscle) {
        // التمرين هيظهر تلقائياً
      },
    );
  }

  /// ⭐ تعديل التمرين (الاسم + العضلة + الملاحظات)
  Future<void> _editExercise(CustomExercise exercise) async {
    HapticHelper.light();

    final nameController = TextEditingController(text: exercise.exerciseName);
    final notesController = TextEditingController(text: exercise.notes ?? '');
    String selectedMuscle = exercise.muscleGroup;

    final result = await showDialog<Map<String, String?>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(Icons.edit, color: AppTheme.primaryColor),
              SizedBox(width: 8),
              Text('تعديل التمرين'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // اسم التمرين
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'اسم التمرين',
                    prefixIcon: Icon(Icons.fitness_center),
                  ),
                ),
                const SizedBox(height: 16),

                // العضلة
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.cardColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedMuscle,
                      isExpanded: true,
                      dropdownColor: AppTheme.surfaceColor,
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
                      onChanged: (value) {
                        if (value != null) {
                          HapticHelper.selection();
                          setDialogState(() => selectedMuscle = value);
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // الملاحظات
                TextField(
                  controller: notesController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظات (اختياري)',
                    hintText: 'مثال: ركز على الفورم البطيء',
                    prefixIcon: Icon(Icons.note),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 8),

                // معلومة
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.accentOrange.withAlpha(26),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.lightbulb_outline,
                        size: 14,
                        color: AppTheme.accentOrange,
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'الملاحظات هتظهر وقت التمرين 💡',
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
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = nameController.text.trim();
                if (name.isEmpty) {
                  HapticHelper.error();
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('اكتب اسم التمرين'),
                      backgroundColor: AppTheme.errorColor,
                    ),
                  );
                  return;
                }
                Navigator.pop(ctx, {
                  'name': name,
                  'muscle': selectedMuscle,
                  'notes': notesController.text.trim(),
                });
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );

    if (result != null && mounted) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final provider =
      Provider.of<CustomExercisesProvider>(context, listen: false);

      bool success = true;

      // تحديث الاسم لو اتغير
      if (result['name'] != exercise.exerciseName) {
        success = await provider.updateExerciseName(
          id: exercise.id,
          userId: auth.userId!,
          newName: result['name']!,
        );

        if (!success && mounted) {
          HapticHelper.error();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('❌ يوجد تمرين بنفس الاسم'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
          return;
        }
      }

      // تحديث العضلة لو اتغيرت
      if (result['muscle'] != exercise.muscleGroup) {
        await provider.updateExerciseMuscle(
          id: exercise.id,
          userId: auth.userId!,
          newMuscle: result['muscle']!,
        );
      }

      // تحديث الملاحظات
      await provider.updateNotes(
        id: exercise.id,
        userId: auth.userId!,
        notes: result['notes']?.isEmpty == true ? null : result['notes'],
      );

      if (mounted) {
        HapticHelper.success();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ تم حفظ التعديلات'),
            backgroundColor: AppTheme.secondaryColor,
          ),
        );
      }
    }
  }

  /// حذف تمرين
  Future<void> _deleteExercise(CustomExercise exercise) async {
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
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'هل تريد حذف "${exercise.exerciseName}"؟',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.accentOrange.withAlpha(26),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: AppTheme.accentOrange,
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'التمارين الموجودة في الخطط الحالية لن تتأثر',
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
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final provider =
      Provider.of<CustomExercisesProvider>(context, listen: false);

      await provider.deleteExercise(exercise.id, auth.userId!);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🗑️ تم حذف "${exercise.exerciseName}"'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('قائمة التمارين'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'إضافة تمرين',
            onPressed: _addNewExercise,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'ابحث عن تمرين...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    HapticHelper.light();
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (value) {
                setState(() => _searchQuery = value);
              },
            ),
          ),

          // Muscle Filter
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _MuscleChip(
                  label: 'الكل',
                  isSelected: _selectedMuscle == null,
                  onTap: () {
                    HapticHelper.selection();
                    setState(() => _selectedMuscle = null);
                  },
                ),
                ...AppConstants.muscleGroups.map((muscle) {
                  return _MuscleChip(
                    label: muscle,
                    isSelected: _selectedMuscle == muscle,
                    onTap: () {
                      HapticHelper.selection();
                      setState(() => _selectedMuscle = muscle);
                    },
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Total Counter
          Consumer<CustomExercisesProvider>(
            builder: (context, provider, _) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withAlpha(38),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${provider.exercises.length} تمرين',
                        style: const TextStyle(
                          color: AppTheme.primaryColor,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (provider.isLoading)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 8),

          // Exercises List
          Expanded(
            child: Consumer<CustomExercisesProvider>(
              builder: (context, provider, _) {
                if (provider.isLoading && provider.exercises.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                final widgets = _buildExerciseList(provider);

                if (widgets.isEmpty) {
                  return EmptyState(
                    icon: Icons.search_off,
                    title: 'مفيش تمارين',
                    message: 'جرب فلتر تاني أو أضف تمرين جديد',
                    actionLabel: 'إضافة تمرين',
                    onAction: _addNewExercise,
                  );
                }

                return ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: widgets,
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addNewExercise,
        icon: const Icon(Icons.add),
        label: const Text('تمرين جديد'),
        backgroundColor: AppTheme.secondaryColor,
      ),
    );
  }

  List<Widget> _buildExerciseList(CustomExercisesProvider provider) {
    final List<Widget> widgets = [];
    final muscles = _selectedMuscle != null
        ? [_selectedMuscle!]
        : AppConstants.muscleGroups;

    final exercisesByMuscle = provider.exercisesByMuscle;

    int delay = 0;

    for (final muscle in muscles) {
      final muscleExercises = exercisesByMuscle[muscle] ?? [];

      final filtered = _searchQuery.isEmpty
          ? muscleExercises
          : muscleExercises
          .where((e) => e.exerciseName.contains(_searchQuery))
          .toList();

      if (filtered.isEmpty) continue;

      // عنوان العضلة
      widgets.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withAlpha(38),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  muscle,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${filtered.length}',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      );

      // التمارين
      for (final exercise in filtered) {
        widgets.add(
          _ExerciseCard(
            exercise: exercise,
            onEdit: () => _editExercise(exercise),
            onDelete: () => _deleteExercise(exercise),
          ).animate().fadeIn(delay: (delay * 30).ms),
        );
        delay++;
      }
    }

    return widgets;
  }
}

// Muscle Chip
class _MuscleChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _MuscleChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(left: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor : AppTheme.cardColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppTheme.textSecondary,
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

// Exercise Card (موحد لكل التمارين)
class _ExerciseCard extends StatelessWidget {
  final CustomExercise exercise;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ExerciseCard({
    required this.exercise,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // أيقونة
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      AppTheme.primaryColor,
                      AppTheme.secondaryColor,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.fitness_center,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),

              // المحتوى
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.exerciseName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    if (exercise.notes != null &&
                        exercise.notes!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.note,
                            size: 12,
                            color: AppTheme.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              exercise.notes!,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                                fontStyle: FontStyle.italic,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              // الأزرار
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.edit,
                      color: AppTheme.primaryColor,
                      size: 22,
                    ),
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
                      size: 22,
                    ),
                    onPressed: onDelete,
                    tooltip: 'حذف',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}