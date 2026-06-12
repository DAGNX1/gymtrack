import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../data/models/user_model.dart';
import '../../../../core/theme/app_theme.dart';

/// بطاقة عرض المعلومات الشخصية
class ProfileInfoCard extends StatelessWidget {
  final UserModel user;
  final VoidCallback onEdit;

  const ProfileInfoCard({
    super.key,
    required this.user,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // العنوان مع زرار التعديل
            Row(
              children: [
                const Icon(
                  Icons.person_outline,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(width: 8),
                const Text(
                  'المعلومات الشخصية',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(
                    Icons.edit,
                    color: AppTheme.primaryColor,
                    size: 20,
                  ),
                  onPressed: onEdit,
                  tooltip: 'تعديل',
                ),
              ],
            ),
            const SizedBox(height: 12),

            // الجنس
            _InfoRow(
              icon: Icons.wc,
              label: 'الجنس',
              value: user.gender?.displayName ?? 'غير محدد',
              emoji: user.gender?.icon,
            ),
            const Divider(),

            // العمر
            _InfoRow(
              icon: Icons.cake_outlined,
              label: 'العمر',
              value: user.age != null ? '${user.age} سنة' : 'غير محدد',
            ),
            const Divider(),

            // تاريخ الميلاد
            _InfoRow(
              icon: Icons.calendar_today,
              label: 'تاريخ الميلاد',
              value: user.birthday != null
                  ? DateFormat('dd MMMM yyyy', 'ar').format(user.birthday!)
                  : 'غير محدد',
            ),
            const Divider(),

            // الطول
            _InfoRow(
              icon: Icons.height,
              label: 'الطول',
              value: user.height != null
                  ? '${user.height!.toStringAsFixed(0)} سم'
                  : 'غير محدد',
            ),
            const Divider(),

            // الوزن الابتدائي
            _InfoRow(
              icon: Icons.monitor_weight_outlined,
              label: 'الوزن الابتدائي',
              value: user.initialWeight != null
                  ? '${user.initialWeight!.toStringAsFixed(1)} كجم'
                  : 'غير محدد',
            ),
            const Divider(),

            // أيام التمرين
            _InfoRow(
              icon: Icons.calendar_month,
              label: 'أيام التمرين/أسبوع',
              value: user.weeklyTarget != null
                  ? '${user.weeklyTarget} أيام'
                  : 'غير محدد',
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? emoji;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.emoji,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.textSecondary, size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          if (emoji != null) ...[
            Text(emoji!, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 6),
          ],
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}