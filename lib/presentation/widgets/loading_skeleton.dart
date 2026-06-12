// 📍 المسار: lib/presentation/widgets/loading_skeleton.dart

import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/theme/app_theme.dart';

/// ويدجت لعرض loading skeleton أثناء تحميل البيانات
class LoadingSkeleton extends StatelessWidget {
  final double? width;
  final double height;
  final BorderRadius? borderRadius;

  const LoadingSkeleton({
    super.key,
    this.width,
    required this.height,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppTheme.cardColor,
      highlightColor: AppTheme.cardColor.withAlpha(180),
      child: Container(
        width: width ?? double.infinity,
        height: height,
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: borderRadius ?? BorderRadius.circular(12),
        ),
      ),
    );
  }
}

/// Skeleton لكارت تمرين
class WorkoutCardSkeleton extends StatelessWidget {
  const WorkoutCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const LoadingSkeleton(
              width: 60,
              height: 60,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LoadingSkeleton(
                    width: MediaQuery.of(context).size.width * 0.5,
                    height: 18,
                  ),
                  const SizedBox(height: 8),
                  LoadingSkeleton(
                    width: MediaQuery.of(context).size.width * 0.3,
                    height: 14,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// شاشة تحميل كاملة بـ Skeletons للـ Home
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Welcome skeleton
        const LoadingSkeleton(width: 200, height: 28),
        const SizedBox(height: 4),
        const LoadingSkeleton(width: 120, height: 14),
        const SizedBox(height: 24),

        // Today workout card skeleton
        Card(
          child: Container(
            height: 220,
            decoration: BoxDecoration(
              color: AppTheme.cardColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Shimmer.fromColors(
              baseColor: AppTheme.cardColor,
              highlightColor: AppTheme.cardColor.withAlpha(180),
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.cardColor,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Last workouts skeleton
        const LoadingSkeleton(width: 130, height: 20),
        const SizedBox(height: 12),
        const WorkoutCardSkeleton(),
        const WorkoutCardSkeleton(),
        const WorkoutCardSkeleton(),
      ],
    );
  }
}