import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../data/models/workout_plan_model.dart';
import '../../../../Providers/auth_provider.dart';
import '../../../../Providers/plan_provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/Utils/haptic_helper.dart';

class PostponeDialog {
  static void show(
      BuildContext context,
      DayPlan dayPlan,
      PlanProvider planProvider,
      VoidCallback onReload,
      ) {
    HapticHelper.light();
    final today = DateTime.now().weekday;
    final auth = Provider.of<AuthProvider>(context, listen: false);

    final availableDays = DayPlan.dayNames.entries
        .where((e) => e.key != today)
        .toList()
      ..sort((a, b) {
        int distanceA = (a.key - today + 7) % 7;
        int distanceB = (b.key - today + 7) % 7;
        if (distanceA == 0) distanceA = 7;
        if (distanceB == 0) distanceB = 7;
        return distanceA.compareTo(distanceB);
      });

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: const Row(
          children: [
            Icon(Icons.schedule, color: AppTheme.accentOrange),
            SizedBox(width: 8),
            Text('تأجيل التمرين'),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'تأجيل "${dayPlan.workoutName}" إلى:',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight:
                  MediaQuery.of(context).size.height * 0.4,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: availableDays.map((entry) {
                      int daysAhead = (entry.key - today + 7) % 7;
                      if (daysAhead == 0) daysAhead = 7;
                      final date = DateTime.now()
                          .add(Duration(days: daysAhead));

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                            AppTheme.primaryColor.withAlpha(51),
                            child: Text(
                              '$daysAhead',
                              style: const TextStyle(
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(
                            entry.value,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${date.day}/${date.month}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_left,
                            color: AppTheme.textSecondary,
                          ),
                          onTap: () async {
                            HapticHelper.success();
                            await planProvider.postponeWorkout(
                                auth.userId!, dayPlan, entry.key);
                            if (context.mounted) {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(
                                SnackBar(
                                  content: Text(
                                      '⏰ تم تأجيل التمرين إلى ${entry.value}'),
                                  backgroundColor:
                                  AppTheme.accentOrange,
                                ),
                              );
                              onReload();
                            }
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
        ],
      ),
    );
  }
}