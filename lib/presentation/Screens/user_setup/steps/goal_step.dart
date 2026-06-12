import 'package:flutter/material.dart';
import '../../../../data/models/user_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/Utils/haptic_helper.dart';
import '../widgets/setup_scaffold.dart';
import '../widgets/setup_button.dart';

/// خطوة 6: اختيار الهدف
class GoalStep extends StatefulWidget {
  final FitnessGoal? initialValue;
  final Function(FitnessGoal) onNext;

  const GoalStep({
    super.key,
    this.initialValue,
    required this.onNext,
  });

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

  void _select(FitnessGoal goal) {
    HapticHelper.selection();
    setState(() => _selected = goal);
  }

  void _handleNext() {
    if (_selected == null) return;
    HapticHelper.success();
    widget.onNext(_selected!);
  }

  Color _getGoalColor(FitnessGoal goal) {
    switch (goal) {
      case FitnessGoal.buildMuscle:
        return AppTheme.primaryColor;
      case FitnessGoal.loseFat:
        return AppTheme.errorColor;
      case FitnessGoal.gainStrength:
        return AppTheme.accentOrange;
      case FitnessGoal.maintainWeight:
        return AppTheme.secondaryColor;
      case FitnessGoal.generalFitness:
        return Colors.purpleAccent;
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
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _GoalCard(
              goal: goal,
              isSelected: _selected == goal,
              color: _getGoalColor(goal),
              onTap: () => _select(goal),
            ),
          );
        }).toList(),
      ),
      bottomButton: SetupButton(
        label: 'التالي',
        icon: Icons.arrow_forward,
        onPressed: _selected != null ? _handleNext : null,
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  final FitnessGoal goal;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _GoalCard({
    required this.goal,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
            colors: [
              color.withAlpha(77),
              color.withAlpha(26),
            ],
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
          boxShadow: isSelected
              ? [
            BoxShadow(
              color: color.withAlpha(51),
              blurRadius: 12,
              spreadRadius: 1,
            ),
          ]
              : null,
        ),
        child: Row(
          children: [
            // الإيموجي
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color.withAlpha(51),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  goal.icon,
                  style: const TextStyle(fontSize: 30),
                ),
              ),
            ),
            const SizedBox(width: 16),

            // النص
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    goal.displayName,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color:
                      isSelected ? Colors.white : AppTheme.textPrimary,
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

            // علامة الاختيار
            if (isSelected)
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check,
                  color: Colors.white,
                  size: 16,
                ),
              ),
          ],
        ),
      ),
    );
  }
}