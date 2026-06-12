import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/Utils/haptic_helper.dart';
import '../widgets/setup_scaffold.dart';
import '../widgets/setup_button.dart';

/// خطوة 7: عدد أيام التمرين في الأسبوع
class WeeklyTargetStep extends StatefulWidget {
  final int? initialValue;
  final Function(int) onNext;

  const WeeklyTargetStep({
    super.key,
    this.initialValue,
    required this.onNext,
  });

  @override
  State<WeeklyTargetStep> createState() => _WeeklyTargetStepState();
}

class _WeeklyTargetStepState extends State<WeeklyTargetStep> {
  int? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialValue;
  }

  void _select(int days) {
    HapticHelper.selection();
    setState(() => _selected = days);
  }

  void _handleNext() {
    if (_selected == null) return;
    HapticHelper.success();
    widget.onNext(_selected!);
  }

  String _getLabel(int days) {
    if (days == 1) return 'يوم واحد';
    if (days == 2) return 'يومين';
    if (days <= 10) return '$days أيام';
    return '$days يوم';
  }

  String _getDescription(int days) {
    if (days <= 2) return 'مبتدئ - مناسب للبداية';
    if (days <= 4) return 'متوسط - توازن مثالي';
    if (days <= 5) return 'متقدم - نتائج سريعة';
    return 'محترف - التزام عالي';
  }

  Color _getColor(int days) {
    if (days <= 2) return AppTheme.secondaryColor;
    if (days <= 4) return AppTheme.primaryColor;
    if (days <= 5) return AppTheme.accentOrange;
    return AppTheme.errorColor;
  }

  @override
  Widget build(BuildContext context) {
    return SetupScaffold(
      icon: Icons.calendar_today_outlined,
      title: 'كام يوم في الأسبوع؟',
      description: 'بتنوي تتمرن كام يوم في الأسبوع؟ 📅',
      iconColor: AppTheme.primaryColor,
      content: Column(
        children: [
          // Grid للأيام
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1,
            ),
            itemCount: 7,
            itemBuilder: (context, index) {
              final days = index + 1;
              final isSelected = _selected == days;
              final color = _getColor(days);

              return GestureDetector(
                onTap: () => _select(days),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? LinearGradient(
                      colors: [
                        color,
                        color.withAlpha(178),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                        : null,
                    color: isSelected ? null : AppTheme.cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color:
                      isSelected ? color : AppTheme.textSecondary.withAlpha(51),
                      width: isSelected ? 2 : 1,
                    ),
                    boxShadow: isSelected
                        ? [
                      BoxShadow(
                        color: color.withAlpha(102),
                        blurRadius: 12,
                        spreadRadius: 1,
                      ),
                    ]
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      '$days',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: isSelected
                            ? Colors.white
                            : AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 24),

          // عرض المعلومات لو في يوم مختار
          if (_selected != null) ...[
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Container(
                key: ValueKey(_selected),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _getColor(_selected!).withAlpha(51),
                      _getColor(_selected!).withAlpha(13),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _getColor(_selected!).withAlpha(77),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      _getLabel(_selected!),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: _getColor(_selected!),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _getDescription(_selected!),
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.cardColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.lightbulb_outline,
                    color: AppTheme.textSecondary,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'اختار عدد الأيام اللي تقدر تلتزم بيها',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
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