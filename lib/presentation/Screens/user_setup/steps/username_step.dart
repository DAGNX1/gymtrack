import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/Utils/haptic_helper.dart';
import '../widgets/setup_scaffold.dart';
import '../widgets/setup_button.dart';

/// خطوة 1: اختيار اسم المستخدم
class UsernameStep extends StatefulWidget {
  final String? initialValue;
  final Function(String) onNext;

  const UsernameStep({
    super.key,
    this.initialValue,
    required this.onNext,
  });

  @override
  State<UsernameStep> createState() => _UsernameStepState();
}

class _UsernameStepState extends State<UsernameStep> {
  late final TextEditingController _controller;
  String _error = '';
  bool _isValid = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue ?? '');

    // ⭐ المهم: راقب التغييرات
    _controller.addListener(_validateInput);

    // ⭐ تحقق من القيمة الابتدائية
    _validateInput();
  }

  @override
  void dispose() {
    _controller.removeListener(_validateInput);
    _controller.dispose();
    super.dispose();
  }

  /// التحقق من المدخل وتحديث حالة الزرار
  void _validateInput() {
    final text = _controller.text.trim();
    final isValid = text.length >= 2 && text.length <= 30;

    if (isValid != _isValid || _error.isNotEmpty) {
      setState(() {
        _isValid = isValid;
        if (isValid) _error = '';
      });
    }
  }

  void _handleNext() {
    final username = _controller.text.trim();

    if (username.isEmpty) {
      setState(() => _error = 'اكتب اسمك');
      HapticHelper.error();
      return;
    }

    if (username.length < 2) {
      setState(() => _error = 'الاسم قصير جداً (حرفين على الأقل)');
      HapticHelper.error();
      return;
    }

    if (username.length > 30) {
      setState(() => _error = 'الاسم طويل جداً (30 حرف كحد أقصى)');
      HapticHelper.error();
      return;
    }

    HapticHelper.success();
    widget.onNext(username);
  }

  @override
  Widget build(BuildContext context) {
    return SetupScaffold(
      icon: Icons.person_outline,
      title: 'إيه اسمك؟',
      description: 'هنناديك بيه في التطبيق 👋',
      iconColor: AppTheme.primaryColor,
      content: Column(
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'اسمك الكامل',
              hintStyle: TextStyle(
                fontSize: 20,
                color: AppTheme.textSecondary.withAlpha(128),
              ),
              filled: true,
              fillColor: AppTheme.cardColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: AppTheme.primaryColor,
                  width: 2,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 20,
              ),
              errorText: _error.isEmpty ? null : _error,
            ),
            onSubmitted: (_) {
              if (_isValid) _handleNext();
            },
          ),
          const SizedBox(height: 16),
          // معلومة
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withAlpha(26),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.lightbulb_outline,
                  color: AppTheme.primaryColor.withAlpha(204),
                  size: 18,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'الاسم ده هيظهر في الترحيب والبروفايل',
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
        onPressed: _isValid ? _handleNext : null,
      ),
    );
  }
}