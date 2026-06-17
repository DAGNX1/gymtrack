import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../Providers/auth_provider.dart';
import '../../Providers/workout_provider.dart';
import '../../Providers/workout_template_provider.dart';
import '../../Providers/custom_exercises_provider.dart';
import '../../data/services/preferences_service.dart';
import '../../data/services/sync_service.dart';
import '../../app/di/injection_container.dart';
import '../../config/theme/app_theme.dart';
import '../../core/utils/page_transitions.dart';
import '../widgets/app_logo.dart';
import 'auth/login_screen.dart';
import 'home/home_screen.dart';
import 'onboarding/onboarding_screen.dart';
import 'user_setup/user_setup_flow.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAndNavigate();
  }

  Future<void> _checkAndNavigate() async {
    await Future.delayed(const Duration(milliseconds: 2000));
    if (!mounted) return;

    final prefs = sl<PreferencesService>();
    final isWelcomeDone = prefs.isOnboardingCompleted;

    if (!isWelcomeDone) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          PageTransitions.fade(const OnboardingScreen()),
        );
      }
      return;
    }

    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          PageTransitions.fade(const LoginScreen()),
        );
      }
      return;
    }

    if (!mounted) return;

    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      await auth.loadCurrentUser();

      if (!mounted) return;

      if (!auth.isProfileComplete) {
        Navigator.pushReplacement(
          context,
          PageTransitions.fade(const UserSetupFlow()),
        );
        return;
      }

      final workoutProvider =
      Provider.of<WorkoutProvider>(context, listen: false);
      final templateProvider =
      Provider.of<WorkoutTemplateProvider>(context, listen: false);
      final exercisesProvider =
      Provider.of<CustomExercisesProvider>(context, listen: false);
      final syncService = sl<SyncService>();

      await workoutProvider.loadData(currentUser.uid);
      if (!mounted) return;

      await templateProvider.loadTemplates(currentUser.uid);
      if (!mounted) return;

      await exercisesProvider.loadExercises(currentUser.uid);
      if (!mounted) return;

      await syncService.initialize(currentUser.uid);
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        PageTransitions.fade(const HomeScreen()),
      );
    } catch (e) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          PageTransitions.fade(const LoginScreen()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.primaryColor.withAlpha(77),
              AppTheme.backgroundColor,
              AppTheme.secondaryColor.withAlpha(51),
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const AppLogo(size: 180)
                  .animate()
                  .scale(duration: 800.ms, curve: Curves.elasticOut)
                  .fadeIn(),
              const SizedBox(height: 32),
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
                ).createShader(bounds),
                child: const Text(
                  'GymTrack',
                  style: TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 2,
                  ),
                ),
              ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.3),
              const SizedBox(height: 12),
              const Text(
                'تابع تطورك في الجيم 💪',
                style: TextStyle(
                  fontSize: 16,
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ).animate().fadeIn(delay: 700.ms).slideY(begin: 0.3),
              const SizedBox(height: 60),
              const SizedBox(
                width: 32, height: 32,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppTheme.primaryColor,
                  ),
                ),
              ).animate().fadeIn(delay: 1000.ms),
            ],
          ),
        ),
      ),
    );
  }
}