import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class Skeleton extends StatelessWidget {
  const Skeleton({
    super.key,
    this.width,
    this.height,
    this.borderRadius,
  });

  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Shimmer.fromColors(
      baseColor: isDark
          ? Colors.white.withAlpha((0.06 * 255).round())
          : scheme.surfaceContainerHighest.withAlpha((0.5 * 255).round()),
      highlightColor: isDark
          ? Colors.white.withAlpha((0.12 * 255).round())
          : scheme.surfaceContainerHighest.withAlpha((0.8 * 255).round()),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: borderRadius ?? BorderRadius.circular(8),
        ),
      ),
    );
  }
}

class SkeletonCard extends StatelessWidget {
  const SkeletonCard({
    super.key,
    this.compact = false,
  });

  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return SizedBox(
        width: 154,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Skeleton(
              width: 98,
              height: 144,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 10),
            const Skeleton(width: double.infinity, height: 16),
            const SizedBox(height: 6),
            const Skeleton(width: 80, height: 12),
          ],
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Skeleton(
          width: 76,
          height: 112,
          borderRadius: BorderRadius.circular(8),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Skeleton(width: double.infinity, height: 18),
              SizedBox(height: 8),
              Skeleton(width: 120, height: 14),
              SizedBox(height: 12),
              Row(
                children: [
                  Skeleton(width: 60, height: 24),
                  SizedBox(width: 6),
                  Skeleton(width: 60, height: 24),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class SkeletonBookCover extends StatelessWidget {
  const SkeletonBookCover({
    super.key,
    this.width = 84,
    this.height = 124,
  });

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      width: width,
      height: height,
      borderRadius: BorderRadius.circular(8),
    );
  }
}

class SkeletonHorizontalBooks extends StatelessWidget {
  const SkeletonHorizontalBooks({
    super.key,
    this.compact = true,
    this.itemCount = 5,
  });

  final bool compact;
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: compact ? 260 : 420,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          return SizedBox(
            width: compact ? 154 : 328,
            child: SkeletonCard(compact: compact),
          );
        },
      ),
    );
  }
}

class SkeletonList extends StatelessWidget {
  const SkeletonList({
    super.key,
    this.itemCount = 5,
    this.padding = const EdgeInsets.symmetric(vertical: 12),
  });

  final int itemCount;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      padding: padding,
      itemCount: itemCount,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => const SkeletonCard(compact: false),
    );
  }
}

class SkeletonHomeSummary extends StatelessWidget {
  const SkeletonHomeSummary({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        Wrap(
          spacing: 18,
          runSpacing: 14,
          children: [
            _skeletonOrb(),
            _skeletonOrb(),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(
            4,
            (_) => const Skeleton(width: 100, height: 32),
          ),
        ),
      ],
    );
  }

  Widget _skeletonOrb() {
    return const Column(
      children: [
        Skeleton(width: 80, height: 80, borderRadius: BorderRadius.all(Radius.circular(40))),
        SizedBox(height: 8),
        Skeleton(width: 60, height: 12),
      ],
    );
  }
}
