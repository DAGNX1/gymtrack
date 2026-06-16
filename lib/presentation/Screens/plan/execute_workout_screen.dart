// 📍 المسار: lib/presentation/Screens/plan/execute_workout_screen.dart

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:confetti/confetti.dart';
import '../../../data/models/exercise_model.dart';
import '../../../data/models/workout_template_model.dart';
import '../../../data/models/workout_session_model.dart';
import '../../../Providers/auth_provider.dart';
import '../../../Providers/workout_provider.dart';
import '../../../Providers/workout_template_provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/Utils/helpers.dart';
import '../../../core/Utils/haptic_helper.dart';
import 'widgets/execute/exercise_execution_card.dart';
import 'widgets/execute/rest_timer_bar.dart';
import 'widgets/execute/set_row.dart';
import 'widgets/execute/workout_progress_bar.dart';

class ExecuteWorkoutScreen extends StatefulWidget {
  final WorkoutTemplate template; // ⭐ بدل DayPlan

  const ExecuteWorkoutScreen({super.key, required this.template});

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
  String? _draftId;
  bool _isLoading = true;
  bool _isResumedSession = false;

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

    WidgetsBinding.instance.addPostFrameCallback((_) => _loadOrCreateDraft());
  }

  Future<void> _loadOrCreateDraft() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final workoutProvider =
    Provider.of<WorkoutProvider>(context, listen: false);

    if (auth.userId == null) {
      setState(() => _isLoading = false);
      return;
    }

    final draft = await workoutProvider.getActiveDraft(
      userId: auth.userId!,
      workoutName: widget.template.name,
    );

    if (draft != null && mounted) {
      _exercises = _buildLiveExercisesFromDraft(draft);
      _draftId = draft.id;
      _isResumedSession = true;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.refresh, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(
                'تم استرجاع التمرين السابق ($_completedSetsCount sets محفوظة)',
                style: const TextStyle(fontSize: 13),
              ),
            ],
          ),
          backgroundColor: AppTheme.primaryColor,
          duration: const Duration(seconds: 3),
        ),
      );
    } else {
      _exercises = _buildLiveExercisesFromTemplate();
    }

    setState(() => _isLoading = false);
  }

  List<LiveExercise> _buildLiveExercisesFromDraft(WorkoutSession draft) {
    return widget.template.exercises.map((templateEx) {
      final draftExercise = draft.exercises.firstWhere(
            (e) => e.exerciseName == templateEx.exerciseName,
        orElse: () => ExerciseLog(
          id: templateEx.id,
          exerciseName: templateEx.exerciseName,
          muscleGroup: templateEx.muscleGroup,
          sets: [],
        ),
      );

      final liveSets = List.generate(templateEx.targetSets, (i) {
        final setNumber = i + 1;

        final savedSet = draftExercise.sets.firstWhere(
              (s) => s.setNumber == setNumber,
          orElse: () => ExerciseSet(
            setNumber: setNumber,
            weight: templateEx.targetWeight,
            reps: templateEx.targetReps,
          ),
        );

        final isCompleted = draftExercise.sets.any(
              (s) => s.setNumber == setNumber,
        );

        return LiveSet(
          setNumber: setNumber,
          weight: savedSet.weight,
          reps: savedSet.reps,
          isCompleted: isCompleted,
        );
      });

      return LiveExercise(
        id: templateEx.id,
        exerciseName: templateEx.exerciseName,
        muscleGroup: templateEx.muscleGroup,
        lastWeight: templateEx.lastWeight,
        sets: liveSets,
      );
    }).toList();
  }

  List<LiveExercise> _buildLiveExercisesFromTemplate() {
    return widget.template.exercises.map((templateEx) {
      final hasLastPerformance = templateEx.lastSetsPerformance != null &&
          templateEx.lastSetsPerformance!.isNotEmpty;

      return LiveExercise(
        id: templateEx.id,
        exerciseName: templateEx.exerciseName,
        muscleGroup: templateEx.muscleGroup,
        lastWeight: templateEx.lastWeight,
        sets: List.generate(templateEx.targetSets, (i) {
          if (hasLastPerformance) {
            final lastSet = templateEx.lastSetsPerformance!.firstWhere(
                  (s) => s.setNumber == i + 1,
              orElse: () => LastSetPerformance(
                setNumber: i + 1,
                weight: templateEx.targetWeight,
                reps: templateEx.targetReps,
              ),
            );
            return LiveSet(
              setNumber: i + 1,
              weight: lastSet.weight,
              reps: lastSet.reps,
              previousWeight: templateEx.lastWeight, // ⭐ الوزن السابق
            );
          }
          return LiveSet(
            setNumber: i + 1,
            weight: templateEx.targetWeight,
            reps: templateEx.targetReps,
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

  Future<void> _autoSave() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final workoutProvider =
    Provider.of<WorkoutProvider>(context, listen: false);

    if (auth.userId == null) return;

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

    if (exercises.isEmpty) return;

    final duration = DateTime.now().difference(_startTime);

    final draftId = await workoutProvider.saveDraftWorkout(
      userId: auth.userId!,
      workoutName: widget.template.name,
      exercises: exercises,
      duration: duration,
    );

    _draftId = draftId;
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

  /// ⭐ تحديث آخر أوزان التمارين في القالب
  Future<void> _updateTemplateLastWeights() async {
    final templateProvider =
    Provider.of<WorkoutTemplateProvider>(context, listen: false);

    for (final exercise in _exercises) {
      final completedSets = exercise.sets.where((s) => s.isCompleted).toList();
      if (completedSets.isEmpty) continue;

      // أعلى وزن
      final maxWeight = completedSets
          .map((s) => s.weight)
          .reduce((a, b) => a > b ? a : b);

      // آخر set
      final lastSet = completedSets.last;

      // كل sets الأداء
      final performance = completedSets
          .map((s) => LastSetPerformance(
        setNumber: s.setNumber,
        weight: s.weight,
        reps: s.reps,
      ))
          .toList();

      await templateProvider.updateLastWeights(
        templateId: widget.template.id,
        exerciseName: exercise.exerciseName,
        lastWeight: maxWeight,
        lastReps: lastSet.reps,
        lastSetsPerformance: performance,
      );
    }
  }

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
              'هتنهي تمرين "${widget.template.name}"؟',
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
    final templateProvider =
    Provider.of<WorkoutTemplateProvider>(context, listen: false);

    await _autoSave();

    if (_draftId != null) {
      await workoutProvider.finalizeWorkout(workoutId: _draftId!);
    }

    // ⭐ تحديث القالب
    await templateProvider.markTemplateUsed(widget.template.id);
    await _updateTemplateLastWeights();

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

  Color _hexToColor(String hex) {
    final cleanHex = hex.replaceAll('#', '');
    return Color(int.parse('FF$cleanHex', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.template.name)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final elapsed = DateTime.now().difference(_startTime);
    final templateColor = _hexToColor(widget.template.colorHex);

    return Stack(
      children: [
        Scaffold(
          resizeToAvoidBottomInset: true,
          appBar: AppBar(
            backgroundColor: templateColor,
            title: Row(
              children: [
                Text(
                  widget.template.icon,
                  style: const TextStyle(fontSize: 22),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.template.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                if (_isResumedSession)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(51),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      '🔄 استكمال',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            actions: [_buildTimerBadge(elapsed)],
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: SafeArea(
            child: Column(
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
                    keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                    itemCount: _exercises.length,
                    itemBuilder: (context, index) {
                      return ExerciseExecutionCard(
                        key: ValueKey(_exercises[index].id),
                        exercise: _exercises[index],
                        exerciseNumber: index + 1,
                        onSetCompleted: () async {
                          _startRestTimer();
                          await _autoSave();
                          setState(() {});
                        },
                        onSetUncompleted: () async {
                          await _autoSave();
                          setState(() {});
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: _buildFinishButton(templateColor),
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
    );
  }

  Widget _buildTimerBadge(Duration elapsed) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(51),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              const Icon(Icons.timer, size: 14, color: Colors.white),
              const SizedBox(width: 4),
              Text(
                Helpers.formatTimer(elapsed),
                style: const TextStyle(
                  color: Colors.white,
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

  Widget _buildFinishButton(Color templateColor) {
    return Container(
      padding: const EdgeInsets.all(12),
      color: AppTheme.surfaceColor,
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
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
                backgroundColor: templateColor,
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