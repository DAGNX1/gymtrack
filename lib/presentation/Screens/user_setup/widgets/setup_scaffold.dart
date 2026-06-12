import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_theme.dart';

/// Scaffold موحد لكل شاشات الـ Setup
///
/// بيوفر تصميم متناسق:
/// - أيقونة كبيرة
/// - عنوان
/// - وصف
/// - المحتوى (المدخلات)
/// - زرار التالي
class SetupScaffold extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Widget content;
  final Widget? bottomButton;
  final Color? iconColor;

  const SetupScaffold({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.content,
    this.bottomButton,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final color = iconColor ?? AppTheme.primaryColor;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 20),

          // الأيقونة
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  color.withAlpha(77),
                  color.withAlpha(26),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withAlpha(51),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Icon(
              icon,
              size: 50,
              color: color,
            ),
          )
              .animate()
              .scale(
            duration: 500.ms,
            curve: Curves.elasticOut,
          )
              .fadeIn(),

          const SizedBox(height: 32),

          // العنوان
          Text(
            title,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.3),

          const SizedBox(height: 12),

          // الوصف
          Text(
            description,
            style: const TextStyle(
              fontSize: 15,
              color: AppTheme.textSecondary,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.3),

          const SizedBox(height: 40),

          // المحتوى
          Expanded(
            child: SingleChildScrollView(
              child: content
                  .animate()
                  .fadeIn(delay: 600.ms)
                  .slideY(begin: 0.2),
            ),
          ),

          // الزرار في الأسفل
          if (bottomButton != null) ...[
            const SizedBox(height: 16),
            bottomButton!
                .animate()
                .fadeIn(delay: 800.ms)
                .slideY(begin: 0.5),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}