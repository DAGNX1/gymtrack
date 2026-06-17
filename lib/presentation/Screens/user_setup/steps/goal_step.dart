import 'package:flutter/material.dart';
import '../../../../data/models/user_model.dart';
import '../../../../config/theme/app_theme.dart';
import '../../../../core/utils/haptic_helper.dart';
import '../widgets/setup_scaffold.dart';
import '../widgets/setup_button.dart';

class GoalStep extends StatefulWidget {
  final FitnessGoal? initialValue;
  final Function(FitnessGoal) onNext;

  const GoalStep({super.key, this.initialValue, required this.onNext});

  @override
  State<GoalStep> createState() => _GoalStepState();
}

class _GoalStepState extends State<GoalStep> {
  FitnessGoal? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialValue;
  }

  Color _getColor(FitnessGoal goal) {
    switch (goal) {
      case FitnessGoal.buildMuscle: return AppTheme.primaryColor;
      case FitnessGoal.loseFat: return AppTheme.errorColor;
      case FitnessGoal.gainStrength: return AppTheme.accentOrange;
      case FitnessGoal.maintainWeight: return AppTheme.secondaryColor;
      case FitnessGoal.generalFitness: return Colors.purpleAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SetupScaffold(
      icon: Icons.flag_outlined,
      title: 'إيه هدفك؟',
      description: 'هنرتب لك الخطة على أساس هدفك 🎯',
      iconColor: AppTheme.accentOrange,
      content: Column(
        children: FitnessGoal.values.map((goal) {
          final isSelected = _selected == goal;
          final color = _getColor(goal);
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GestureDetector(
              onTap: () {
                HapticHelper.selection();
                setState(() => _selected = goal);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? LinearGradient(
                    colors: [color.withAlpha(77), color.withAlpha(26)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                      : null,
                  color: isSelected ? null : AppTheme.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? color : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 56, height: 56,
                      decoration: BoxDecoration(
                        color: color.withAlpha(51),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(goal.icon,
                            style: const TextStyle(fontSize: 30)),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            goal.displayName,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isSelected
                                  ? Colors.white
                                  : AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            goal.description,
                            style: TextStyle(
                              fontSize: 12,
                              color: isSelected
                                  ? Colors.white.withAlpha(204)
                                  : AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isSelected)
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration:
                        BoxDecoration(color: color, shape: BoxShape.circle),
                        child: const Icon(Icons.check,
                            color: Colors.white, size: 16),
                      ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
      bottomButton: SetupButton(
        label: 'التالي',
        icon: Icons.arrow_forward,
        onPressed: _selected != null
            ? () {
          HapticHelper.success();
          widget.onNext(_selected!);
        }
            : null,
      ),
    );
  }
}