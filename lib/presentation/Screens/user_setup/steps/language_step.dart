import 'package:flutter/material.dart';
import '../../../../data/models/user_model.dart';
import '../../../../config/theme/app_theme.dart';
import '../../../../core/utils/haptic_helper.dart';
import '../widgets/setup_scaffold.dart';
import '../widgets/setup_button.dart';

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
            child: GestureDetector(
              onTap: () {
                HapticHelper.selection();
                setState(() => _selected = language);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? const LinearGradient(
                    colors: [
                      AppTheme.primaryColor,
                      AppTheme.secondaryColor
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
                ),
                child: Row(
                  children: [
                    Text(language.flag,
                        style: const TextStyle(fontSize: 40)),
                    const SizedBox(width: 16),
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
                    if (isSelected)
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                            color: Colors.white, shape: BoxShape.circle),
                        child: const Icon(Icons.check,
                            color: AppTheme.primaryColor, size: 18),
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
        onPressed: () {
          HapticHelper.success();
          widget.onNext(_selected);
        },
      ),
    );
  }
}