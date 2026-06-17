import 'package:flutter/material.dart';

class ProgressOrb extends StatelessWidget {
  const ProgressOrb({
    super.key,
    required this.value,
    required this.label,
    this.center,
    this.monthlyCenter,
  }) : assert(
         center != null || monthlyCenter != null,
         'Either center or monthlyCenter must be provided.',
       );

  final double value;
  final String label;
  final String? center;
  final String? monthlyCenter;

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0, 1).toDouble();
    final scheme = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 112, maxWidth: 150),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  monthlyCenter ?? center!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '${(clamped * 100).round()}%',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: clamped,
            minHeight: 8,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: scheme.outlineVariant.withAlpha(
              (.42 * 255).round(),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
