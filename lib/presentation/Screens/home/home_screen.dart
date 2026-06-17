import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../Providers/auth_provider.dart';
import '../../../Providers/workout_provider.dart';
import '../../../Providers/custom_exercises_provider.dart';
import '../../../Providers/workout_template_provider.dart';
import '../../../core/utils/haptic_helper.dart';
import '../workouts/workouts_screen.dart';
import '../statistics/statistics_screen.dart';
import 'widgets/dashboard_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 1;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      const WorkoutsScreen(),
      DashboardTab(onReload: _loadData),
      const StatisticsScreen(),
    ];
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.userId == null) return;

    final workoutProvider =
    Provider.of<WorkoutProvider>(context, listen: false);
    final customExercisesProvider =
    Provider.of<CustomExercisesProvider>(context, listen: false);
    final templateProvider =
    Provider.of<WorkoutTemplateProvider>(context, listen: false);

    await workoutProvider.loadData(auth.userId!);
    if (!mounted) return;
    await customExercisesProvider.loadExercises(auth.userId!);
    await templateProvider.loadTemplates(auth.userId!);
  }

  void _onTabChanged(int index) {
    HapticHelper.selection();
    setState(() => _currentIndex = index);
    if (index == 1) _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabChanged,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.fitness_center),
            label: 'التمارين',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'الرئيسية',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'الإحصائيات',
          ),
        ],
      ),
    );
  }
}