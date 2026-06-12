import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:confetti/confetti.dart';
import 'dart:math' as math;
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../user_setup_flow.dart';
import '../widgets/setup_button.dart';

/// خطوة 9: شاشة الاحتفال والتأكيد
class CompletionStep extends StatefulWidget {
  final SetupData data;
  final bool isLoading;
  final VoidCallback onFinish;

  const CompletionStep({
    super.key,
    required this.data,
    required this.isLoading,
    required this.onFinish,
  });

  @override
  State<CompletionStep> createState() => _CompletionStepState();
}

class _CompletionStepState extends State<CompletionStep> {
  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );

    // شغل الكونفتي بعد ثانية
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) _confettiController.play();
      });
    });
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  int _calculateAge() {
    if (widget.data.birthday == null) return 0;
    final now = DateTime.now();
    int age = now.year - widget.data.birthday!.year;
    if (now.month < widget.data.birthday!.month ||
        (now.month == widget.data.birthday!.month &&
            now.day < widget.data.birthday!.day)) {
      age--;
    }
    return age;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // المحتوى
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 20),

              // الأيقونة الكبيرة
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [
                      AppTheme.secondaryColor,
                      AppTheme.primaryColor,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.secondaryColor.withAlpha(102),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.check_circle,
                  size: 70,
                  color: Colors.white,
                ),
              )
                  .animate()
                  .scale(
                duration: 600.ms,
                curve: Curves.elasticOut,
              )
                  .fadeIn(),

              const SizedBox(height: 24),

              // عنوان الاحتفال
              Text(
                'تمام يا ${widget.data.username}! 🎉',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
                textAlign: TextAlign.center,
              )
                  .animate()
                  .fadeIn(delay: 300.ms)
                  .slideY(begin: 0.3),

              const SizedBox(height: 8),

              const Text(
                'جاهز نبدأ رحلتك مع GymTrack 💪',
                style: TextStyle(
                  fontSize: 15,
                  color: AppTheme.textSecondary,
                ),
                textAlign: TextAlign.center,
              ).animate().fadeIn(delay: 500.ms),

              const SizedBox(height: 24),

              // ملخص البيانات
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _SummaryCard(
                        items: [
                          _SummaryItem(
                            icon: Icons.person,
                            label: 'الاسم',
                            value: widget.data.username ?? '',
                          ),
                          _SummaryItem(
                            icon: Icons.wc,
                            label: 'الجنس',
                            value: widget.data.gender?.displayName ?? '',
                          ),
                          _SummaryItem(
                            icon: Icons.cake,
                            label: 'العمر',
                            value: '${_calculateAge()} سنة',
                          ),
                          _SummaryItem(
                            icon: Icons.monitor_weight,
                            label: 'الوزن',
                            value:
                            '${widget.data.weight?.toStringAsFixed(1)} كجم',
                          ),
                          _SummaryItem(
                            icon: Icons.height,
                            label: 'الطول',
                            value:
                            '${widget.data.height?.toStringAsFixed(0)} سم',
                          ),
                          _SummaryItem(
                            icon: Icons.flag,
                            label: 'الهدف',
                            value: widget.data.goal?.displayName ?? '',
                          ),
                          _SummaryItem(
                            icon: Icons.calendar_today,
                            label: 'أيام التمرين',
                            value:
                            '${widget.data.weeklyTarget} أيام/أسبوع',
                          ),
                          _SummaryItem(
                            icon: Icons.language,
                            label: 'اللغة',
                            value: widget.data.language.displayName,
                          ),
                        ],
                      )
                          .animate()
                          .fadeIn(delay: 700.ms)
                          .slideY(begin: 0.2),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // زرار البداية
              SetupButton(
                label: 'يلا نبدأ 🚀',
                icon: Icons.rocket_launch,
                isLoading: widget.isLoading,
                onPressed: widget.onFinish,
                color: AppTheme.secondaryColor,
              )
                  .animate()
                  .fadeIn(delay: 900.ms)
                  .slideY(begin: 0.5),

              const SizedBox(height: 16),
            ],
          ),
        ),

        // الكونفتي
        Align(
          alignment: Alignment.topCenter,
          child: ConfettiWidget(
            confettiController: _confettiController,
            blastDirection: math.pi / 2,
            maxBlastForce: 5,
            minBlastForce: 2,
            emissionFrequency: 0.05,
            numberOfParticles: 50,
            gravity: 0.1,
            colors: const [
              AppTheme.primaryColor,
              AppTheme.secondaryColor,
              AppTheme.accentOrange,
              Colors.amber,
              Colors.purple,
            ],
          ),
        ),
      ],
    );
  }
}

/// كارت ملخص البيانات
class _SummaryCard extends StatelessWidget {
  final List<_SummaryItem> items;

  const _SummaryCard({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.primaryColor.withAlpha(51),
        ),
      ),
      child: Column(
        children: items.map((item) {
          final isLast = item == items.last;
          return Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withAlpha(38),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    item.icon,
                    color: AppTheme.primaryColor,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
                Text(
                  item.value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _SummaryItem {
  final IconData icon;
  final String label;
  final String value;

  const _SummaryItem({
    required this.icon,
    required this.label,
    required this.value,
  });
}