// 📍 المسار: lib/presentation/Screens/plan/widgets/execute/exercise_execution_card.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../../Providers/custom_exercises_provider.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/Utils/helpers.dart';
import 'set_row.dart';

class LiveExercise {
  final String id;
  final String exerciseName;
  final String muscleGroup;
  final double? lastWeight;
  final List<LiveSet> sets;

  LiveExercise({
    required this.id,
    required this.exerciseName,
    required this.muscleGroup,
    this.lastWeight,
    required this.sets,
  });
}

class ExerciseExecutionCard extends StatefulWidget {
  final LiveExercise exercise;
  final int exerciseNumber;
  final VoidCallback onSetCompleted;
  final VoidCallback onSetUncompleted;

  const ExerciseExecutionCard({
    super.key,
    required this.exercise,
    required this.exerciseNumber,
    required this.onSetCompleted,
    required this.onSetUncompleted,
  });

  @override
  State<ExerciseExecutionCard> createState() =>
      _ExerciseExecutionCardState();
}

class _ExerciseExecutionCardState extends State<ExerciseExecutionCard> {
  late final List<TextEditingController> _weightControllers;
  late final List<TextEditingController> _repsControllers;

  @override
  void initState() {
    super.initState();
    _weightControllers = widget.exercise.sets.map((s) {
      return TextEditingController(
        text: s.weight > 0 ? Helpers.formatWeight(s.weight) : '',
      );
    }).toList();

    _repsControllers = widget.exercise.sets.map((s) {
      return TextEditingController(
        text: s.reps > 0 ? '${s.reps}' : '',
      );
    }).toList();
  }

  @override
  void dispose() {
    for (final c in _weightControllers) {
      c.dispose();
    }
    for (final c in _repsControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _toggleSetComplete(int index) {
    final set = widget.exercise.sets[index];

    if (!set.isCompleted) {
      final weight = double.tryParse(_weightControllers[index].text);
      final reps = int.tryParse(_repsControllers[index].text);
      if (weight != null) set.weight = weight;
      if (reps != null) set.reps = reps;
    }

    setState(() => set.isCompleted = !set.isCompleted);

    if (set.isCompleted) {
      widget.onSetCompleted();
    } else {
      widget.onSetUncompleted();
    }
  }

  @override
  Widget build(BuildContext context) {
    final completedSets =
        widget.exercise.sets.where((s) => s.isCompleted).length;
    final totalSets = widget.exercise.sets.length;
    final allCompleted = completedSets == totalSets;
    final hasStarted = completedSets > 0;
    final isCurrent = hasStarted && !allCompleted;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: isCurrent
            ? [
          BoxShadow(
            color: AppTheme.primaryColor.withAlpha(77),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ]
            : allCompleted
            ? [
          BoxShadow(
            color: AppTheme.secondaryColor.withAlpha(51),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ]
            : null,
      ),
      child: Card(
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: allCompleted
              ? const BorderSide(
            color: AppTheme.secondaryColor,
            width: 2,
          )
              : isCurrent
              ? const BorderSide(
            color: AppTheme.primaryColor,
            width: 2,
          )
              : BorderSide.none,
        ),
        child: Column(
          children: [
            _buildHeader(completedSets, totalSets, allCompleted, isCurrent),
            _buildSetsTable(),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
      int completedSets, int totalSets, bool allCompleted, bool isCurrent) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: allCompleted
            ? LinearGradient(
          colors: [
            AppTheme.secondaryColor.withAlpha(38),
            AppTheme.secondaryColor.withAlpha(13),
          ],
        )
            : isCurrent
            ? LinearGradient(
          colors: [
            AppTheme.primaryColor.withAlpha(38),
            AppTheme.primaryColor.withAlpha(13),
          ],
        )
            : null,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // رقم التمرين / علامة الإنتهاء
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: allCompleted
                      ? const LinearGradient(
                    colors: [
                      AppTheme.secondaryColor,
                      AppTheme.primaryColor,
                    ],
                  )
                      : isCurrent
                      ? const LinearGradient(
                    colors: [
                      AppTheme.primaryColor,
                      AppTheme.secondaryColor,
                    ],
                  )
                      : null,
                  color: allCompleted || isCurrent
                      ? null
                      : AppTheme.cardColor,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: allCompleted || isCurrent
                      ? [
                    BoxShadow(
                      color: (allCompleted
                          ? AppTheme.secondaryColor
                          : AppTheme.primaryColor)
                          .withAlpha(102),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                      : null,
                ),
                child: Center(
                  child: allCompleted
                      ? const Icon(
                    Icons.check,
                    color: Colors.white,
                    size: 24,
                  )
                      : Text(
                    '${widget.exerciseNumber}',
                    style: TextStyle(
                      color: isCurrent
                          ? Colors.white
                          : AppTheme.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // اسم التمرين + العضلة
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.exercise.exerciseName,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: allCompleted
                                  ? AppTheme.secondaryColor
                                  : AppTheme.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Badge للتمرين الحالي
                        if (isCurrent)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'حالي',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withAlpha(38),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            widget.exercise.muscleGroup,
                            style: const TextStyle(
                              color: AppTheme.primaryColor,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$completedSets/$totalSets sets',
                          style: TextStyle(
                            color: allCompleted
                                ? AppTheme.secondaryColor
                                : AppTheme.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // أعلى وزن سابق
              if (widget.exercise.lastWeight != null &&
                  widget.exercise.lastWeight! > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.accentOrange.withAlpha(38),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'أعلى',
                        style: TextStyle(
                          fontSize: 9,
                          color: AppTheme.accentOrange,
                        ),
                      ),
                      Text(
                        '${Helpers.formatWeight(widget.exercise.lastWeight!)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.accentOrange,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),

          // الملاحظات (لو موجودة)
          Consumer<CustomExercisesProvider>(
            builder: (context, provider, _) {
              final notes = provider.getNotesByName(
                widget.exercise.exerciseName,
              );
              if (notes == null || notes.isEmpty) {
                return const SizedBox.shrink();
              }
              return Container(
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.accentOrange.withAlpha(26),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppTheme.accentOrange.withAlpha(77),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.lightbulb_outline,
                      size: 16,
                      color: AppTheme.accentOrange,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        notes,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.accentOrange,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSetsTable() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 40,
                  child: Text(
                    'Set',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                      color: AppTheme.textSecondary.withAlpha(204),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      'الوزن (كجم)',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                        color: AppTheme.textSecondary.withAlpha(204),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      'التكرارات',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                        color: AppTheme.textSecondary.withAlpha(204),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 50),
              ],
            ),
          ),
          Container(
            height: 1,
            color: AppTheme.textSecondary.withAlpha(26),
          ),
          // Sets
          ...List.generate(widget.exercise.sets.length, (index) {
            return SetRow(
              set: widget.exercise.sets[index],
              weightController: _weightControllers[index],
              repsController: _repsControllers[index],
              onToggle: () => _toggleSetComplete(index),
            );
          }),
        ],
      ),
    );
  }
}