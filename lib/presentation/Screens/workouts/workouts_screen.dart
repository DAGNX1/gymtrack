// 📍 المسار: lib/presentation/Screens/workouts/workouts_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../Providers/auth_provider.dart';
import '../../../Providers/workout_template_provider.dart';
import '../../../data/models/workout_template_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/Utils/haptic_helper.dart';
import '../../../core/Utils/page_transitions.dart';
import '../../widgets/empty_state.dart';
import '../exercises_management/manage_exercises_screen.dart';
import '../plan/execute_workout_screen.dart';
import 'create_template_screen.dart';

class WorkoutsScreen extends StatefulWidget {
  const WorkoutsScreen({super.key});

  @override
  State<WorkoutsScreen> createState() => _WorkoutsScreenState();
}

class _WorkoutsScreenState extends State<WorkoutsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadTemplates());
  }

  Future<void> _loadTemplates() async {
    if (!mounted) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.userId == null) return;

    final provider =
    Provider.of<WorkoutTemplateProvider>(context, listen: false);
    await provider.loadTemplates(auth.userId!);
  }

  void _openCreateTemplate() {
    HapticHelper.light();
    Navigator.push(
      context,
      PageTransitions.slideFromRight(
        const CreateTemplateScreen(),
      ),
    ).then((_) => _loadTemplates());
  }
  void _openExercisesManagement() {
    HapticHelper.light();
    Navigator.push(
      context,
      PageTransitions.slideFromRight(
        const ManageExercisesScreen(),
      ),
    );
  }

  Future<void> _deleteTemplate(WorkoutTemplate template) async {
    HapticHelper.medium();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Row(
          children: [
            Icon(Icons.warning_amber, color: AppTheme.errorColor),
            SizedBox(width: 8),
            Text('حذف القالب'),
          ],
        ),
        content: Text('هل تريد حذف "${template.name}"؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.delete, size: 18),
            label: const Text('حذف'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      HapticHelper.success();
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final provider =
      Provider.of<WorkoutTemplateProvider>(context, listen: false);

      await provider.deleteTemplate(template.id, auth.userId!);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🗑️ تم حذف "${template.name}"'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('تمارينك 💪'),
        actions: [
          // ⭐ زرار إدارة قائمة التمارين
          IconButton(
            icon: const Icon(Icons.list_alt),
            tooltip: 'قائمة التمارين',
            onPressed: _openExercisesManagement,
          ),
        ],
      ),
      body: Consumer<WorkoutTemplateProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.templates.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!provider.hasTemplates) {
            return _EmptyTemplatesView(onCreate: _openCreateTemplate);
          }

          return RefreshIndicator(
            onRefresh: () async {
              HapticHelper.light();
              await _loadTemplates();
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Header info
                _HeaderInfo(count: provider.templates.length)
                    .animate()
                    .fadeIn()
                    .slideY(begin: -0.2),
                const SizedBox(height: 16),

                // قائمة القوالب
                ...provider.templates.asMap().entries.map((entry) {
                  final index = entry.key;
                  final template = entry.value;
                  return _TemplateCard(
                    template: template,
                    onTap: () {
                      HapticHelper.medium();
                      Navigator.push(
                        context,
                        PageTransitions.slideFromBottom(
                          ExecuteWorkoutScreen(template: template),
                        ),
                      ).then((_) => _loadTemplates());
                    },
                    onEdit: () {
                      HapticHelper.light();
                      Navigator.push(
                        context,
                        PageTransitions.slideFromRight(
                          CreateTemplateScreen(template: template),
                        ),
                      ).then((_) => _loadTemplates());
                    },
                    onDelete: () => _deleteTemplate(template),
                  )
                      .animate()
                      .fadeIn(delay: (index * 80).ms)
                      .slideX(begin: 0.2);
                }),

                const SizedBox(height: 100),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateTemplate,
        icon: const Icon(Icons.add),
        label: const Text('قالب جديد'),
        backgroundColor: AppTheme.primaryColor,
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// Header Info
// ═══════════════════════════════════════════════
class _HeaderInfo extends StatelessWidget {
  final int count;

  const _HeaderInfo({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryColor.withAlpha(38),
            AppTheme.secondaryColor.withAlpha(38),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppTheme.primaryColor.withAlpha(77),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withAlpha(51),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.fitness_center,
              color: AppTheme.primaryColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'عندك $count قالب',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'اختار أي قالب تبدأ بيه التمرين',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// Template Card
// ═══════════════════════════════════════════════
class _TemplateCard extends StatelessWidget {
  final WorkoutTemplate template;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TemplateCard({
    required this.template,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  Color _hexToColor(String hex) {
    final cleanHex = hex.replaceAll('#', '');
    return Color(int.parse('FF$cleanHex', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final color = _hexToColor(template.colorHex);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: color.withAlpha(77),
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  // أيقونة القالب
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          color,
                          color.withAlpha(178),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: color.withAlpha(102),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        template.icon,
                        style: const TextStyle(fontSize: 28),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),

                  // التفاصيل
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          template.name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (template.description != null &&
                            template.description!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            template.description!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _InfoBadge(
                              icon: Icons.fitness_center,
                              text: '${template.exerciseCount} تمارين',
                            ),
                            const SizedBox(width: 6),
                            _InfoBadge(
                              icon: Icons.repeat,
                              text: '${template.totalSets} sets',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // قائمة الخيارات
                  PopupMenuButton<String>(
                    icon: const Icon(
                      Icons.more_vert,
                      color: AppTheme.textSecondary,
                    ),
                    color: AppTheme.surfaceColor,
                    onSelected: (value) {
                      if (value == 'edit') onEdit();
                      if (value == 'delete') onDelete();
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit, color: AppTheme.primaryColor),
                            SizedBox(width: 8),
                            Text('تعديل'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, color: AppTheme.errorColor),
                            SizedBox(width: 8),
                            Text('حذف',
                                style: TextStyle(color: AppTheme.errorColor)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // آخر استخدام
              if (template.lastUsedAt != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: template.isOverdue
                        ? AppTheme.accentOrange.withAlpha(26)
                        : AppTheme.secondaryColor.withAlpha(26),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        template.isOverdue
                            ? Icons.schedule
                            : Icons.check_circle,
                        size: 14,
                        color: template.isOverdue
                            ? AppTheme.accentOrange
                            : AppTheme.secondaryColor,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'آخر مرة: ${template.lastUsedText}',
                        style: TextStyle(
                          fontSize: 11,
                          color: template.isOverdue
                              ? AppTheme.accentOrange
                              : AppTheme.secondaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'استخدمته ${template.timesUsed}x',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withAlpha(26),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.lightbulb_outline,
                        size: 14,
                        color: AppTheme.primaryColor,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'لم تستخدم هذا القالب بعد',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // زرار ابدأ
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onTap,
                  icon: const Icon(Icons.play_arrow_rounded, size: 22),
                  label: const Text(
                    'ابدأ التمرين',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: color,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// Info Badge
// ═══════════════════════════════════════════════
class _InfoBadge extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoBadge({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: AppTheme.textSecondary),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════
// Empty State
// ═══════════════════════════════════════════════
class _EmptyTemplatesView extends StatelessWidget {
  final VoidCallback onCreate;

  const _EmptyTemplatesView({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primaryColor.withAlpha(77),
                    AppTheme.secondaryColor.withAlpha(77),
                  ],
                ),
              ),
              child: const Icon(
                Icons.fitness_center,
                size: 60,
                color: Colors.white,
              ),
            ).animate().scale(curve: Curves.elasticOut).fadeIn(),
            const SizedBox(height: 24),
            const Text(
              'ابدأ بإنشاء قالب تمرين 💪',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.3),
            const SizedBox(height: 12),
            const Text(
              'اعمل قوالب لتمارينك المختلفة\nزي Push Day, Pull Day, Leg Day\nوابدأ تتمرن في أي يوم بتختار',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
                height: 1.6,
              ),
            ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.3),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: const Text('إنشاء أول قالب'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 14,
                ),
              ),
            ).animate().fadeIn(delay: 600.ms).scale(),
          ],
        ),
      ),
    );
  }
}