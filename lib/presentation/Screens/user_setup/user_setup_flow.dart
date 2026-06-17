import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../Providers/auth_provider.dart';
import '../../../data/models/user_model.dart';
import '../../../config/theme/app_theme.dart';
import '../../../core/utils/haptic_helper.dart';
import '../../../core/utils/page_transitions.dart';
import '../home/home_screen.dart';
import 'steps/username_step.dart';
import 'steps/gender_step.dart';
import 'steps/birthday_step.dart';
import 'steps/weight_step.dart';
import 'steps/height_step.dart';
import 'steps/goal_step.dart';
import 'steps/weekly_target_step.dart';
import 'steps/language_step.dart';
import 'steps/completion_step.dart';
import 'widgets/setup_progress_bar.dart';

class SetupData {
  String? username;
  Gender? gender;
  DateTime? birthday;
  double? weight;
  double? height;
  FitnessGoal? goal;
  int? weeklyTarget;
  AppLanguage language = AppLanguage.arabic;

  bool get isComplete =>
      username != null &&
          username!.isNotEmpty &&
          gender != null &&
          birthday != null &&
          weight != null &&
          height != null &&
          goal != null &&
          weeklyTarget != null;
}

class UserSetupFlow extends StatefulWidget {
  const UserSetupFlow({super.key});

  @override
  State<UserSetupFlow> createState() => _UserSetupFlowState();
}

class _UserSetupFlowState extends State<UserSetupFlow> {
  final PageController _pageController = PageController();
  final SetupData _data = SetupData();
  int _currentStep = 0;
  bool _isSaving = false;

  static const int _totalSteps = 9;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextStep() {
    HapticHelper.light();
    if (_currentStep < _totalSteps - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousStep() {
    HapticHelper.light();
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _finishSetup() async {
    if (!_data.isComplete) {
      HapticHelper.error();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('في بيانات ناقصة، راجع الخطوات'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final success = await auth.completeOnboarding(
        username: _data.username!,
        gender: _data.gender!,
        birthday: _data.birthday!,
        initialWeight: _data.weight!,
        height: _data.height!,
        goal: _data.goal!,
        weeklyTarget: _data.weeklyTarget!,
        language: _data.language,
      );

      if (success && mounted) {
        HapticHelper.success();
        Navigator.pushReplacement(
          context,
          PageTransitions.fade(const HomeScreen()),
        );
      } else if (mounted) {
        HapticHelper.error();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('حدث خطأ في حفظ البيانات'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentStep == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentStep > 0) _previousStep();
      },
      child: Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: SafeArea(
          child: Column(
            children: [
              SetupProgressBar(
                currentStep: _currentStep,
                totalSteps: _totalSteps - 1,
                onBack: _currentStep > 0 && _currentStep < _totalSteps - 1
                    ? _previousStep
                    : null,
              ),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (index) =>
                      setState(() => _currentStep = index),
                  children: [
                    UsernameStep(
                      initialValue: _data.username,
                      onNext: (username) {
                        _data.username = username;
                        _nextStep();
                      },
                    ),
                    GenderStep(
                      initialValue: _data.gender,
                      onNext: (gender) {
                        _data.gender = gender;
                        _nextStep();
                      },
                    ),
                    BirthdayStep(
                      initialValue: _data.birthday,
                      onNext: (birthday) {
                        _data.birthday = birthday;
                        _nextStep();
                      },
                    ),
                    WeightStep(
                      initialValue: _data.weight,
                      onNext: (weight) {
                        _data.weight = weight;
                        _nextStep();
                      },
                    ),
                    HeightStep(
                      initialValue: _data.height,
                      onNext: (height) {
                        _data.height = height;
                        _nextStep();
                      },
                    ),
                    GoalStep(
                      initialValue: _data.goal,
                      onNext: (goal) {
                        _data.goal = goal;
                        _nextStep();
                      },
                    ),
                    WeeklyTargetStep(
                      initialValue: _data.weeklyTarget,
                      onNext: (target) {
                        _data.weeklyTarget = target;
                        _nextStep();
                      },
                    ),
                    LanguageStep(
                      initialValue: _data.language,
                      onNext: (language) {
                        _data.language = language;
                        _nextStep();
                      },
                    ),
                    CompletionStep(
                      data: _data,
                      isLoading: _isSaving,
                      onFinish: _finishSetup,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}