import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/services/sync_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/Utils/haptic_helper.dart';

/// مؤشر حالة المزامنة في الـ AppBar
///
/// بيعرض الحالات دي:
/// - 🟢 متزامن: كل حاجة مرفوعة
/// - 🟠 معلق: فيه بيانات لسه مترفعتش
/// - 🔵 جاري الرفع: المزامنة شغالة
/// - ⚫ أوفلاين: مفيش انترنت
class SyncStatusIndicator extends StatelessWidget {
  const SyncStatusIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SyncService>(
      builder: (context, sync, _) {
        // اختار الـ widget المناسب حسب الحالة
        Widget indicator;

        switch (sync.status) {
          case SyncStatus.syncing:
            indicator = _buildSyncing();
            break;

          case SyncStatus.success:
            indicator = _buildSynced();
            break;

          case SyncStatus.error:
            indicator = _buildError();
            break;

          case SyncStatus.offline:
          case SyncStatus.idle:
          // لو مفيش نت → أوفلاين
            if (!sync.isOnline) {
              indicator = _buildOffline(sync.pendingCount);
            }
            // لو فيه pending → معلق
            else if (sync.hasPending) {
              indicator = _buildPending(sync.pendingCount);
            }
            // كله تمام
            else {
              indicator = _buildSynced();
            }
            break;
        }

        // اضافة GestureDetector عشان المستخدم يقدر يضغط ويعمل sync يدوي
        return GestureDetector(
          onTap: () => _handleTap(context, sync),
          child: indicator,
        );
      },
    );
  }

  /// التعامل مع الضغط على المؤشر
  Future<void> _handleTap(BuildContext context, SyncService sync) async {
    HapticHelper.light();

    // لو مفيش نت
    if (!sync.isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.cloud_off, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text('لا يوجد اتصال بالإنترنت'),
            ],
          ),
          backgroundColor: AppTheme.textSecondary,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    // لو شغال sync دلوقتي
    if (sync.status == SyncStatus.syncing) {
      return;
    }

    // اعمل sync يدوي
    final result = await sync.syncManually();

    if (!context.mounted) return;

    // اعرض النتيجة
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor: result.success
            ? AppTheme.secondaryColor
            : AppTheme.errorColor,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ═══════════════════════ Indicators ═══════════════════════

  /// 🔵 جاري الرفع
  Widget _buildSyncing() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withAlpha(38),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppTheme.primaryColor,
            ),
          ),
          SizedBox(width: 6),
          Text(
            'جاري الرفع',
            style: TextStyle(
              fontSize: 11,
              color: AppTheme.primaryColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  /// ⚫ أوفلاين
  Widget _buildOffline(int pending) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.textSecondary.withAlpha(38),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off,
            size: 14,
            color: AppTheme.textSecondary,
          ),
          const SizedBox(width: 4),
          Text(
            pending > 0 ? '$pending معلق' : 'أوفلاين',
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  /// 🟠 معلق (فيه بيانات مترفعتش)
  Widget _buildPending(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.accentOrange.withAlpha(38),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_upload,
            size: 14,
            color: AppTheme.accentOrange,
          ),
          const SizedBox(width: 4),
          Text(
            '$count معلق',
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.accentOrange,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  /// 🟢 متزامن
  Widget _buildSynced() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.secondaryColor.withAlpha(38),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.cloud_done,
            size: 14,
            color: AppTheme.secondaryColor,
          ),
          SizedBox(width: 4),
          Text(
            'متزامن',
            style: TextStyle(
              fontSize: 11,
              color: AppTheme.secondaryColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  /// 🔴 خطأ
  Widget _buildError() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.errorColor.withAlpha(38),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error_outline,
            size: 14,
            color: AppTheme.errorColor,
          ),
          SizedBox(width: 4),
          Text(
            'فشل',
            style: TextStyle(
              fontSize: 11,
              color: AppTheme.errorColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}