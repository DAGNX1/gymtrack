import 'package:flutter/material.dart';
import '../../../../data/models/user_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/Utils/haptic_helper.dart';
import '../widgets/setup_scaffold.dart';
import '../widgets/setup_button.dart';

/// خطوة 8: اختيار اللغة
class LanguageStep extends StatefulWidget {
  final AppLanguage initialValue;
  final Function(AppLanguage) onNext;

  const LanguageStep({
    super.key,
    required this.initialValue,
    required this.onNext,
  });

  @override
  State<LanguageStep> createState() => _LanguageStepState();
}

class _LanguageStepState extends State<LanguageStep> {
  late AppLanguage _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialValue;
  }

  void _select(AppLanguage language) {
    HapticHelper.selection();
    setState(() => _selected = language);
  }

  void _handleNext() {
    HapticHelper.success();
    widget.onNext(_selected);
  }

  @override
  Widget build(BuildContext context) {
    return SetupScaffold(
      icon: Icons.language,
      title: 'اللغة المفضلة؟',
      description: 'اختار اللغة اللي تريحك في التطبيق 🌍',
      iconColor: AppTheme.primaryColor,
      content: Column(
        children: AppLanguage.values.map((language) {
          final isSelected = _selected == language;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _LanguageCard(
              language: language,
              isSelected: isSelected,
              onTap: () => _select(language),
            ),
          );
        }).toList(),
      ),
      bottomButton: SetupButton(
        label: 'التالي',
        icon: Icons.arrow_forward,
        onPressed: _handleNext,
      ),
    );
  }
}

class _LanguageCard extends StatelessWidget {
  final AppLanguage language;
  final bool isSelected;
  final VoidCallback onTap;

  const _LanguageCard({
    required this.language,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
            colors: [
              AppTheme.primaryColor,
              AppTheme.secondaryColor,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
              : null,
          color: isSelected ? null : AppTheme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? AppTheme.primaryColor
                : AppTheme.textSecondary.withAlpha(51),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
            BoxShadow(
              color: AppTheme.primaryColor.withAlpha(77),
              blurRadius: 12,
              spreadRadius: 1,
            ),
          ]
              : null,
        ),
        child: Row(
          children: [
            // العلم
            Text(
              language.flag,
              style: const TextStyle(fontSize: 40),
            ),
            const SizedBox(width: 16),

            // الاسم
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    language.displayName,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isSelected
                          ? Colors.white
                          : AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    language.code.toUpperCase(),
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
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check,
                  color: AppTheme.primaryColor,
                  size: 18,
                ),
              ),
          ],
        ),
      ),
    );
  }
}