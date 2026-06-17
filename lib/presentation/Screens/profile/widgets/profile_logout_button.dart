import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../Providers/auth_provider.dart';
import '../../../../Providers/workout_provider.dart';
import '../../../../Providers/workout_template_provider.dart';
import '../../../../Providers/custom_exercises_provider.dart';
import '../../../../data/services/sync_service.dart';
import '../../../../app/di/injection_container.dart';
import '../../../../config/theme/app_theme.dart';
import '../../../../core/utils/haptic_helper.dart';
import '../../../../core/utils/page_transitions.dart';
import '../../auth/login_screen.dart';

class ProfileLogoutButton extends StatelessWidget {
  const ProfileLogoutButton({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    HapticHelper.light();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: const Row(
          children: [
            Icon(Icons.logout, color: AppTheme.errorColor),
            SizedBox(width: 8),
            Text('تسجيل خروج'),
          ],
        ),
        content: const Text(
          'هل تريد تسجيل الخروج من التطبيق؟\n\n'
              'البيانات المحفوظة محلياً هتفضل موجودة.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorColor),
            child: const Text('خروج'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      HapticHelper.medium();
      final auth = Provider.of<AuthProvider>(context, listen: false);
      Provider.of<WorkoutProvider>(context, listen: false).clear();
      Provider.of<WorkoutTemplateProvider>(context, listen: false).clear();
      Provider.of<CustomExercisesProvider>(context, listen: false).clear();
      sl<SyncService>().cleanup();
      await auth.logout();
      if (context.mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          PageTransitions.fade(const LoginScreen()),
              (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: () => _confirmLogout(context),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.errorColor.withAlpha(38),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.logout, color: AppTheme.errorColor),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'تسجيل خروج',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.errorColor,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'الخروج من حسابك',
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_left, color: AppTheme.errorColor),
            ],
          ),
        ),
      ),
    );
  }
}