// 📍 المسار: lib/presentation/Screens/profile/profile_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../Providers/auth_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/Utils/page_transitions.dart';
import '../../widgets/app_logo.dart';
import 'widgets/profile_avatar.dart';
import 'widgets/profile_info_card.dart';
import 'widgets/profile_settings_card.dart';
import 'widgets/profile_logout_button.dart';
import 'edit/edit_profile_screen.dart';
import 'edit/delete_account_dialog.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _openEditProfile(BuildContext context) {
    Navigator.push(
      context,
      PageTransitions.slideFromRight(const EditProfileScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الملف الشخصي 👤'),
        actions: [
          Consumer<AuthProvider>(
            builder: (context, auth, _) {
              if (auth.user == null) return const SizedBox.shrink();
              return IconButton(
                icon: const Icon(Icons.edit),
                tooltip: 'تعديل البيانات',
                onPressed: () => _openEditProfile(context),
              );
            },
          ),
        ],
      ),
      body: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          final user = auth.user;

          if (user == null) {
            return const Center(
              child: Text(
                'لم يتم تسجيل الدخول',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 16,
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const ProfileAvatar()
                  .animate()
                  .fadeIn()
                  .slideY(begin: -0.2),
              const SizedBox(height: 24),

              _SectionHeader(
                icon: Icons.person,
                title: 'بياناتك الشخصية',
                color: AppTheme.primaryColor,
              ).animate().fadeIn(delay: 100.ms),
              const SizedBox(height: 8),

              ProfileInfoCard(
                user: user,
                onEdit: () => _openEditProfile(context),
              )
                  .animate()
                  .fadeIn(delay: 150.ms)
                  .slideY(begin: 0.2),
              const SizedBox(height: 24),

              _SectionHeader(
                icon: Icons.settings,
                title: 'الإعدادات',
                color: AppTheme.accentOrange,
              ).animate().fadeIn(delay: 200.ms),
              const SizedBox(height: 8),

              ProfileSettingsCard(user: user)
                  .animate()
                  .fadeIn(delay: 250.ms)
                  .slideY(begin: 0.2),
              const SizedBox(height: 24),

              _SectionHeader(
                icon: Icons.account_circle,
                title: 'الحساب',
                color: AppTheme.errorColor,
              ).animate().fadeIn(delay: 300.ms),
              const SizedBox(height: 8),

              const ProfileLogoutButton()
                  .animate()
                  .fadeIn(delay: 350.ms)
                  .slideY(begin: 0.2),

              const SizedBox(height: 12),

              _DeleteAccountButton(
                onPressed: () => DeleteAccountDialog.show(context),
              )
                  .animate()
                  .fadeIn(delay: 400.ms)
                  .slideY(begin: 0.2),

              const SizedBox(height: 32),

              // ⭐ Footer مع AppLogo
              _AppInfoFooter()
                  .animate()
                  .fadeIn(delay: 500.ms),

              const SizedBox(height: 16),
            ],
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 4, bottom: 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withAlpha(38),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeleteAccountButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _DeleteAccountButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onPressed,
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
                child: const Icon(
                  Icons.delete_forever,
                  color: AppTheme.errorColor,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'حذف الحساب',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.errorColor,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'حذف كل بياناتك بشكل نهائي',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_left,
                color: AppTheme.errorColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppInfoFooter extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: [
          // ⭐ Logo
          const AppLogo(size: 80, showShadow: false),
          const SizedBox(height: 8),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [
                AppTheme.primaryColor,
                AppTheme.secondaryColor,
              ],
            ).createShader(bounds),
            child: const Text(
              'GymTrack',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'الإصدار 1.0.0',
            style: TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}