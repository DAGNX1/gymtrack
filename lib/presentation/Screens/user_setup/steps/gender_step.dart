import 'package:flutter/material.dart';
import '../../../../data/models/user_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/Utils/haptic_helper.dart';
import '../widgets/setup_scaffold.dart';
import '../widgets/setup_button.dart';

/// خطوة 2: اختيار الجنس
class GenderStep extends StatefulWidget {
  final Gender? initialValue;
  final Function(Gender) onNext;

  const GenderStep({
    super.key,
    this.initialValue,
    required this.onNext,
  });

  @override
  State<GenderStep> createState() => _GenderStepState();
}

class _GenderStepState extends State<GenderStep> {
  Gender? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialValue;
  }

  void _select(Gender gender) {
    HapticHelper.selection();
    setState(() => _selected = gender);
  }

  void _handleNext() {
    if (_selected == null) return;
    HapticHelper.success();
    widget.onNext(_selected!);
  }

  @override
  Widget build(BuildContext context) {
    return SetupScaffold(
      icon: Icons.wc,
      title: 'إيه نوعك؟',
      description: 'هنحسب الإحصائيات بدقة أكتر',
      iconColor: AppTheme.secondaryColor,
      content: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _GenderCard(
                  gender: Gender.male,
                  isSelected: _selected == Gender.male,
                  onTap: () => _select(Gender.male),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _GenderCard(
                  gender: Gender.female,
                  isSelected: _selected == Gender.female,
                  onTap: () => _select(Gender.female),
                ),
              ),
            ],
          ),
        ],
      ),
      bottomButton: SetupButton(
        label: 'التالي',
        icon: Icons.arrow_forward,
        onPressed: _selected != null ? _handleNext : null,
      ),
    );
  }
}

class _GenderCard extends StatelessWidget {
  final Gender gender;
  final bool isSelected;
  final VoidCallback onTap;

  const _GenderCard({
    required this.gender,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = gender == Gender.male
        ? AppTheme.primaryColor
        : Colors.pinkAccent;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
            colors: [
              color.withAlpha(102),
              color.withAlpha(51),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
              : null,
          color: isSelected ? null : AppTheme.cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : Colors.transparent,
            width: 2,
          ),
          boxShadow: isSelected
              ? [
            BoxShadow(
              color: color.withAlpha(77),
              blurRadius: 15,
              spreadRadius: 2,
            ),
          ]
              : null,
        ),
        child: Column(
          children: [
            Text(
              gender.icon,
              style: const TextStyle(fontSize: 60),
            ),
            const SizedBox(height: 12),
            Text(
              gender.displayName,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : AppTheme.textPrimary,
              ),
            ),
            if (isSelected) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  Icons.check,
                  color: color,
                  size: 18,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}