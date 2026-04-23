import 'package:flutter/material.dart';
import 'shimmer/shimmer.dart';

class SkeletonLoader extends StatelessWidget {
  final double width;
  final double height;
  final BorderRadius? borderRadius;

  const SkeletonLoader({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Shimmer.fromColors(
      baseColor: isDark ? const Color(0xFF1E293B) : Colors.grey[300]!,
      highlightColor: isDark ? const Color(0xFF334155) : Colors.grey[100]!,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: borderRadius ?? BorderRadius.circular(12),
        ),
      ),
    );
  }
}

class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkeletonLoader(width: double.infinity, height: 80, borderRadius: BorderRadius.all(Radius.circular(16))),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: SkeletonLoader(width: double.infinity, height: 100, borderRadius: BorderRadius.circular(20))),
              const SizedBox(width: 12),
              Expanded(child: SkeletonLoader(width: double.infinity, height: 100, borderRadius: BorderRadius.circular(20))),
            ],
          ),
          const SizedBox(height: 24),
          const SkeletonLoader(width: double.infinity, height: 60, borderRadius: BorderRadius.all(Radius.circular(12))),
          const SizedBox(height: 24),
          const SkeletonLoader(width: double.infinity, height: 150, borderRadius: BorderRadius.all(Radius.circular(16))),
          const SizedBox(height: 24),
          const SkeletonLoader(width: 150, height: 20),
          const SizedBox(height: 12),
          const SkeletonLoader(width: double.infinity, height: 120, borderRadius: BorderRadius.all(Radius.circular(20))),
        ],
      ),
    );
  }
}
