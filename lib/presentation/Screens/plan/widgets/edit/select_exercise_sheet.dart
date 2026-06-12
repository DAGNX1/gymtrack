import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../../Providers/custom_exercises_provider.dart';
import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/Utils/haptic_helper.dart';
import '../../../../widgets/empty_state.dart';
import 'muscle_chip.dart';
import 'add_custom_exercise_dialog.dart';

class SelectExerciseSheet extends StatefulWidget {
  final Function(String name, String muscle) onSelect;

  const SelectExerciseSheet({super.key, required this.onSelect});

  @override
  State<SelectExerciseSheet> createState() => _SelectExerciseSheetState();
}

class _SelectExerciseSheetState extends State<SelectExerciseSheet> {
  String? _selectedMuscle;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAddCustomExercise() {
    HapticHelper.light();
    Navigator.pop(context);

    Future.delayed(const Duration(milliseconds: 200), () {
      if (!mounted) return;

      AddCustomExerciseDialog.show(
        context: context,
        onAdded: (name, muscle) {
          widget.onSelect(name, muscle);
        },
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.textSecondary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'اختار التمرين',
                      style: TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _showAddCustomExercise,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text(
                      'تمرين جديد',
                      style: TextStyle(fontSize: 13),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.secondaryColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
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
              const SizedBox(height: 16),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    MuscleChip(
                      label: 'الكل',
                      isSelected: _selectedMuscle == null,
                      onTap: () {
                        HapticHelper.selection();
                        setState(() => _selectedMuscle = null);
                      },
                    ),
                    ...AppConstants.muscleGroups.map((muscle) {
                      return MuscleChip(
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
              Expanded(
                child: Consumer<CustomExercisesProvider>(
                  builder: (context, provider, _) {
                    return ListView(
                      controller: scrollController,
                      children: _buildExerciseList(provider),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _buildExerciseList(CustomExercisesProvider provider) {
    final List<Widget> widgets = [];
    final muscles = _selectedMuscle != null
        ? [_selectedMuscle!]
        : AppConstants.muscleGroups;

    final exercisesByMuscle = provider.exercisesByMuscle;

    for (final muscle in muscles) {
      final muscleExercises = exercisesByMuscle[muscle] ?? [];

      final filtered = _searchQuery.isEmpty
          ? muscleExercises
          : muscleExercises
          .where((e) => e.exerciseName.contains(_searchQuery))
          .toList();

      if (filtered.isEmpty) continue;

      widgets.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          muscle,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryColor,
            fontSize: 14,
          ),
        ),
      ));

      for (final exercise in filtered) {
        widgets.add(
          Card(
            margin: const EdgeInsets.symmetric(vertical: 4),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppTheme.primaryColor.withAlpha(38),
                radius: 18,
                child: const Icon(
                  Icons.fitness_center,
                  size: 16,
                  color: AppTheme.primaryColor,
                ),
              ),
              title: Text(exercise.exerciseName),
              subtitle: exercise.notes != null
                  ? Text(
                exercise.notes!,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textSecondary,
                  fontStyle: FontStyle.italic,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              )
                  : null,
              trailing: const Icon(Icons.chevron_left,
                  color: AppTheme.textSecondary),
              onTap: () =>
                  widget.onSelect(exercise.exerciseName, muscle),
            ),
          ),
        );
      }
    }

    if (widgets.isEmpty) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            children: [
              const EmptyState(
                icon: Icons.search_off,
                title: 'مفيش نتائج',
                message: 'جرب اسم تاني أو أضف تمرين جديد',
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _showAddCustomExercise,
                icon: const Icon(Icons.add),
                label: const Text('إضافة تمرين جديد'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.secondaryColor,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return widgets;
  }
}