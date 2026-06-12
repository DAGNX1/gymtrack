import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:confetti/confetti.dart';
import '../../../data/models/exercise_model.dart';
import '../../../data/models/workout_plan_model.dart';
import '../../../data/models/workout_session_model.dart';
import '../../../Providers/auth_provider.dart';
import '../../../Providers/workout_provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/Utils/helpers.dart';
import '../../../core/Utils/haptic_helper.dart';
import 'widgets/execute/exercise_execution_card.dart';
import 'widgets/execute/rest_timer_bar.dart';
import 'widgets/execute/set_row.dart';
import 'widgets/execute/workout_progress_bar.dart';

class ExecuteWorkoutScreen extends StatefulWidget {
  final DayPlan dayPlan;

  const ExecuteWorkoutScreen({super.key, required this.dayPlan});

  @override
  State<ExecuteWorkoutScreen> createState() => _ExecuteWorkoutScreenState();
}

class _ExecuteWorkoutScreenState extends State<ExecuteWorkoutScreen> {
  List<LiveExercise> _exercises = [];
  late DateTime _startTime;
  Timer? _workoutTimer;
  Timer? _restTimer;
  int _restSeconds = 0;
  late ConfettiController _confettiController;
  String? _draftId; // ⭐ ID الـ Draft الحالي
  bool _isLoading = true;
  bool _isResumedSession = false; // ⭐ هل ده استكمال جلسة سابقة؟

  @override
  void initState() {
    super.initState();
    _startTime = DateTime.now();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );

    _workoutTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });

    // ⭐ تحقق من وجود Draft بعد ما الـ widget يتبني
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadOrCreateDraft());
  }

  /// ⭐ تحميل Draft موجود أو إنشاء جديد
  Future<void> _loadOrCreateDraft() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final workoutProvider =
    Provider.of<WorkoutProvider>(context, listen: false);

    if (auth.userId == null) {
      setState(() => _isLoading = false);
      return;
    }

    // تحقق من Draft موجود
    final draft = await workoutProvider.getActiveDraft(
      userId: auth.userId!,
      workoutName: widget.dayPlan.workoutName,
    );

    if (draft != null && mounted) {
      // ⭐ موجود Draft → كمل منه
      _exercises = _buildLiveExercisesFromDraft(draft);
      _draftId = draft.id;
      _isResumedSession = true;

      // عرض رسالة
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.refresh, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(
                'تم استرجاع التمرين السابق (${_completedSetsCount} sets محفوظة)',
                style: const TextStyle(fontSize: 13),
              ),
            ],
          ),
          backgroundColor: AppTheme.primaryColor,
          duration: const Duration(seconds: 3),
        ),
      );
    } else {
      // ⭐ ابدأ تمرين جديد
      _exercises = _buildLiveExercisesFromPlan();
    }

    setState(() => _isLoading = false);
  }

  /// ⭐ بناء التمارين من Draft موجود
  List<LiveExercise> _buildLiveExercisesFromDraft(WorkoutSession draft) {
    return widget.dayPlan.exercises.map((planned) {
      // ابحث عن التمرين في الـ Draft
      final draftExercise = draft.exercises.firstWhere(
            (e) => e.exerciseName == planned.exerciseName,
        orElse: () => ExerciseLog(
          id: planned.id,
          exerciseName: planned.exerciseName,
          muscleGroup: planned.muscleGroup,
          sets: [],
        ),
      );

      // ابني الـ LiveExercise
      final liveSets = List.generate(planned.targetSets, (i) {
        final setNumber = i + 1;

        // تحقق إذا كان الـ set مسجل في الـ Draft
        final savedSet = draftExercise.sets.firstWhere(
              (s) => s.setNumber == setNumber,
          orElse: () => ExerciseSet(
            setNumber: setNumber,
            weight: planned.targetWeight,
            reps: planned.targetReps,
          ),
        );

        final isCompleted = draftExercise.sets.any(
              (s) => s.setNumber == setNumber,
        );

        return LiveSet(
          setNumber: setNumber,
          weight: savedSet.weight,
          reps: savedSet.reps,
          isCompleted: isCompleted, // ⭐ يكمل من حيث وقف
        );
      });

      return LiveExercise(
        id: planned.id,
        exerciseName: planned.exerciseName,
        muscleGroup: planned.muscleGroup,
        lastWeight: planned.lastWeight,
        sets: liveSets,
      );
    }).toList();
  }

  /// بناء التمارين من الخطة (تمرين جديد)
  List<LiveExercise> _buildLiveExercisesFromPlan() {
    return widget.dayPlan.exercises.map((planned) {
      final hasLastPerformance = planned.lastSetsPerformance != null &&
          planned.lastSetsPerformance!.isNotEmpty;

      return LiveExercise(
        id: planned.id,
        exerciseName: planned.exerciseName,
        muscleGroup: planned.muscleGroup,
        lastWeight: planned.lastWeight,
        sets: List.generate(planned.targetSets, (i) {
          if (hasLastPerformance) {
            final lastSet = planned.lastSetsPerformance!.firstWhere(
                  (s) => s.setNumber == i + 1,
              orElse: () => LastSetPerformance(
                setNumber: i + 1,
                weight: planned.targetWeight,
                reps: planned.targetReps,
              ),
            );
            return LiveSet(
              setNumber: i + 1,
              weight: lastSet.weight,
              reps: lastSet.reps,
            );
          }
          return LiveSet(
            setNumber: i + 1,
            weight: planned.targetWeight,
            reps: planned.targetReps,
          );
        }),
      );
    }).toList();
  }

  @override
  void dispose() {
    _workoutTimer?.cancel();
    _restTimer?.cancel();
    _confettiController.dispose();
    super.dispose();
  }

  /// ⭐ الحفظ التلقائي - يتنادي بعد كل set
  Future<void> _autoSave() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final workoutProvider =
    Provider.of<WorkoutProvider>(context, listen: false);

    if (auth.userId == null) return;

    // ابني الـ exercises من الـ completed sets
    final exercises = _exercises
        .map((ex) {
      final completedSets =
      ex.sets.where((s) => s.isCompleted).toList();
      return ExerciseLog(
        id: ex.id,
        exerciseName: ex.exerciseName,
        muscleGroup: ex.muscleGroup,
        sets: completedSets
            .map((s) => ExerciseSet(
          setNumber: s.setNumber,
          weight: s.weight,
          reps: s.reps,
        ))
            .toList(),
      );
    })
        .where((ex) => ex.sets.isNotEmpty)
        .toList();

    if (exercises.isEmpty) {
      debugPrint('⏭️ No sets to save yet');
      return;
    }

    final duration = DateTime.now().difference(_startTime);

    final draftId = await workoutProvider.saveDraftWorkout(
      userId: auth.userId!,
      workoutName: widget.dayPlan.workoutName,
      exercises: exercises,
      duration: duration,
    );

    _draftId = draftId;
    debugPrint('💾 Auto-saved (draft): $draftId');
  }

  void _startRestTimer() {
    _restTimer?.cancel();
    setState(() => _restSeconds = AppConstants.defaultRestDuration);

    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_restSeconds <= 0) {
        timer.cancel();
        _restTimer = null;
        if (mounted) {
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('⏰ خلصت الراحة! يلا بقى 💪'),
              backgroundColor: AppTheme.secondaryColor,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } else {
        if (mounted) setState(() => _restSeconds--);
      }
    });
  }

  void _stopRestTimer() {
    _restTimer?.cancel();
    _restTimer = null;
    setState(() => _restSeconds = 0);
  }

  bool get _hasCompletedSets =>
      _exercises.any((ex) => ex.sets.any((s) => s.isCompleted));

  int get _completedSetsCount => _exercises.fold<int>(
      0, (sum, ex) => sum + ex.sets.where((s) => s.isCompleted).length);

  int get _totalSetsCount =>
      _exercises.fold<int>(0, (sum, ex) => sum + ex.sets.length);

  /// ⭐ إنهاء التمرين (تحويل من Draft لـ Final)
  Future<void> _finishWorkout() async {
    if (!_hasCompletedSets) {
      HapticHelper.error();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('خلص set واحد على الأقل ✅'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    // ⭐ تأكيد قبل الإنهاء
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: AppTheme.secondaryColor),
            SizedBox(width: 8),
            Text('إنهاء التمرين؟'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'هتنهي تمرين "${widget.dayPlan.workoutName}"؟',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withAlpha(26),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: AppTheme.primaryColor,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'خلصت $_completedSetsCount من $_totalSetsCount sets',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('كمل'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.check, size: 18),
            label: const Text('إنهاء'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.secondaryColor,
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    HapticHelper.heavy();

    final workoutProvider =
    Provider.of<WorkoutProvider>(context, listen: false);

    // ⭐ احفظ آخر تحديث
    await _autoSave();

    // ⭐ حول لـ Final
    if (_draftId != null) {
      await workoutProvider.finalizeWorkout(workoutId: _draftId!);
    }

    if (mounted) {
      final duration = DateTime.now().difference(_startTime);
      _showSummaryDialog(duration);
    }
  }

  void _showSummaryDialog(Duration duration) {
    _confettiController.play();

    final totalSets = _completedSetsCount;
    final totalVolume = _exercises.fold<double>(0, (sum, ex) {
      return sum +
          ex.sets
              .where((s) => s.isCompleted)
              .fold<double>(0, (s, set) => s + (set.weight * set.reps));
    });

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Row(
          children: [
            Text('💪 ', style: TextStyle(fontSize: 24)),
            Text('تمرين ممتاز!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SummaryRow(
              icon: Icons.timer,
              label: 'المدة',
              value: Helpers.formatDuration(duration),
            ),
            _SummaryRow(
              icon: Icons.repeat,
              label: 'المجموعات',
              value: '$totalSets sets',
            ),
            _SummaryRow(
              icon: Icons.monitor_weight,
              label: 'الحجم الكلي',
              value: '${Helpers.formatWeight(totalVolume)} كجم',
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.secondaryColor,
            ),
            child: const Text('تمام 🎉'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.dayPlan.workoutName)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final elapsed = DateTime.now().difference(_startTime);

    return PopScope(
      canPop: true, // ⭐ يقدر يخرج بدون تأكيد لأن كل حاجة متحفظة
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && _hasCompletedSets) {
          // عرض رسالة إن البيانات محفوظة
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('💾 تم حفظ تقدمك تلقائياً'),
              backgroundColor: AppTheme.primaryColor,
              duration: Duration(seconds: 2),
            ),
          );
        }
      },
      child: Stack(
        children: [
          Scaffold(
            appBar: AppBar(
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.dayPlan.workoutName,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_isResumedSession)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.accentOrange.withAlpha(51),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        '🔄 استكمال',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppTheme.accentOrange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
              actions: [_buildTimerBadge(elapsed)],
            ),
            body: Column(
              children: [
                WorkoutProgressBar(
                  completed: _completedSetsCount,
                  total: _totalSetsCount,
                ),
                if (_restSeconds > 0)
                  RestTimerBar(
                    seconds: _restSeconds,
                    onAddTime: () => setState(() => _restSeconds += 15),
                    onStop: _stopRestTimer,
                  ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _exercises.length,
                    itemBuilder: (context, index) {
                      return ExerciseExecutionCard(
                        key: ValueKey(_exercises[index].id),
                        exercise: _exercises[index],
                        exerciseNumber: index + 1,
                        onSetCompleted: () async {
                          _startRestTimer();
                          await _autoSave(); // ⭐ حفظ تلقائي
                          setState(() {});
                        },
                        onSetUncompleted: () async {
                          await _autoSave(); // ⭐ حفظ تلقائي
                          setState(() {});
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
            bottomNavigationBar: _buildFinishButton(),
          ),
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
      ),
    );
  }

  Widget _buildTimerBadge(Duration elapsed) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withAlpha(51),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              const Icon(Icons.timer, size: 14, color: AppTheme.primaryColor),
              const SizedBox(width: 4),
              Text(
                Helpers.formatTimer(elapsed),
                style: const TextStyle(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFinishButton() {
    return Container(
      padding: const EdgeInsets.all(12),
      color: AppTheme.surfaceColor,
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ⭐ مؤشر الحفظ التلقائي
            if (_hasCompletedSets)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.cloud_done,
                      size: 14,
                      color: AppTheme.secondaryColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'محفوظ تلقائياً ($_completedSetsCount/$_totalSetsCount)',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.secondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ElevatedButton.icon(
              onPressed: _finishWorkout,
              icon: const Icon(Icons.check_circle, size: 20),
              label: const Text(
                'إنهاء التمرين',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.secondaryColor,
                padding: const EdgeInsets.symmetric(vertical: 14),
                minimumSize: const Size(double.infinity, 50),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.primaryColor),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(color: AppTheme.textSecondary)),
          const Spacer(),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}