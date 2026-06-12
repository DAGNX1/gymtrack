import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/Utils/haptic_helper.dart';
import '../widgets/setup_scaffold.dart';
import '../widgets/setup_button.dart';

/// خطوة 3: اختيار تاريخ الميلاد
class BirthdayStep extends StatefulWidget {
  final DateTime? initialValue;
  final Function(DateTime) onNext;

  const BirthdayStep({
    super.key,
    this.initialValue,
    required this.onNext,
  });

  @override
  State<BirthdayStep> createState() => _BirthdayStepState();
}

class _BirthdayStepState extends State<BirthdayStep> {
  DateTime? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialValue;
  }

  int? get _age {
    if (_selected == null) return null;
    final now = DateTime.now();
    int age = now.year - _selected!.year;
    if (now.month < _selected!.month ||
        (now.month == _selected!.month && now.day < _selected!.day)) {
      age--;
    }
    return age;
  }

  Future<void> _pickDate() async {
    HapticHelper.light();

    final now = DateTime.now();
    final eighteenYearsAgo = DateTime(now.year - 18, now.month, now.day);
    final hundredYearsAgo = DateTime(now.year - 100, now.month, now.day);
    final tenYearsAgo = DateTime(now.year - 10, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: _selected ?? eighteenYearsAgo,
      firstDate: hundredYearsAgo,
      lastDate: tenYearsAgo,
      locale: const Locale('ar'),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.primaryColor,
              onPrimary: Colors.white,
              surface: AppTheme.surfaceColor,
              onSurface: AppTheme.textPrimary,
            ),
            dialogBackgroundColor: AppTheme.surfaceColor,
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      HapticHelper.selection();
      setState(() => _selected = picked);
    }
  }

  void _handleNext() {
    if (_selected == null) return;
    HapticHelper.success();
    widget.onNext(_selected!);
  }

  @override
  Widget build(BuildContext context) {
    return SetupScaffold(
      icon: Icons.cake_outlined,
      title: 'تاريخ ميلادك؟',
      description: 'علشان نحسب عمرك ونقدم لك نصايح مناسبة 🎂',
      iconColor: AppTheme.accentOrange,
      content: Column(
        children: [
          // كارت اختيار التاريخ
          GestureDetector(
            onTap: _pickDate,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _selected != null
                      ? AppTheme.accentOrange
                      : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Column(
                children: [
                  if (_selected != null) ...[
                    // التاريخ المختار
                    Text(
                      DateFormat('dd MMMM yyyy', 'ar').format(_selected!),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // العمر
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.accentOrange.withAlpha(51),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'عمرك: $_age سنة',
                        style: const TextStyle(
                          color: AppTheme.accentOrange,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ] else ...[
                    Icon(
                      Icons.calendar_month,
                      size: 50,
                      color: AppTheme.textSecondary.withAlpha(128),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'اضغط لاختيار التاريخ',
                      style: TextStyle(
                        fontSize: 16,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // معلومة
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.accentOrange.withAlpha(26),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: AppTheme.accentOrange.withAlpha(204),
                  size: 18,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'لازم تكون 10 سنين على الأقل',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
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