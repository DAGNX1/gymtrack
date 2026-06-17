import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/services/sync_service.dart';
import '../../config/theme/app_colors.dart';
import '../../core/utils/haptic_helper.dart';

class SyncStatusIndicator extends StatelessWidget {
  const SyncStatusIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SyncService>(
      builder: (context, sync, _) {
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
            if (!sync.isOnline) {
              indicator = _buildOffline(sync.pendingCount);
            } else if (sync.hasPending) {
              indicator = _buildPending(sync.pendingCount);
            } else {
              indicator = _buildSynced();
            }
            break;
        }

        return GestureDetector(
          onTap: () => _handleTap(context, sync),
          child: indicator,
        );
      },
    );
  }

  Future<void> _handleTap(BuildContext context, SyncService sync) async {
    HapticHelper.light();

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
          backgroundColor: AppColors.textSecondary,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (sync.status == SyncStatus.syncing) return;

    final result = await sync.syncManually();
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor:
        result.success ? AppColors.success : AppColors.error,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildSyncing() {
    return _StatusChip(
      color: AppColors.primary,
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 12, height: 12,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primary,
            ),
          ),
          SizedBox(width: 6),
          Text('جاري الرفع',
              style: TextStyle(fontSize: 11, color: AppColors.primary,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildOffline(int pending) {
    return _StatusChip(
      color: AppColors.textSecondary,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            pending > 0 ? '$pending معلق' : 'أوفلاين',
            style: const TextStyle(fontSize: 11,
                color: AppColors.textSecondary, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildPending(int count) {
    return _StatusChip(
      color: AppColors.warning,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_upload, size: 14, color: AppColors.warning),
          const SizedBox(width: 4),
          Text(
            '$count معلق',
            style: const TextStyle(fontSize: 11,
                color: AppColors.warning, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildSynced() {
    return _StatusChip(
      color: AppColors.success,
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cloud_done, size: 14, color: AppColors.success),
          SizedBox(width: 4),
          Text('متزامن',
              style: TextStyle(fontSize: 11, color: AppColors.success,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildError() {
    return _StatusChip(
      color: AppColors.error,
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 14, color: AppColors.error),
          SizedBox(width: 4),
          Text('فشل',
              style: TextStyle(fontSize: 11, color: AppColors.error,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final Color color;
  final Widget child;

  const _StatusChip({required this.color, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha(38),
        borderRadius: BorderRadius.circular(20),
      ),
      child: child,
    );
  }
}