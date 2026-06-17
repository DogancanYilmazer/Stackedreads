import 'package:flutter/material.dart';

import '../../../../app/localization/app_strings.dart';
import '../../../../shared/widgets/glass_panel.dart';

class MonthlyReadingChart extends StatelessWidget {
  const MonthlyReadingChart({
    super.key,
    required this.monthlyData,
    this.barColor,
  });

  final List<int> monthlyData;
  final Color? barColor;

  static const _monthKeys = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static const _monthKeysTr = [
    'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
    'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
  ];

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final scheme = Theme.of(context).colorScheme;
    final maxValue = monthlyData.isEmpty
        ? 1
        : monthlyData.reduce((a, b) => a > b ? a : b);
    final safeMax = maxValue <= 0 ? 1 : maxValue;
    final months = s.localeCode == 'tr' ? _monthKeysTr : _monthKeys;

    return GlassPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.t('booksThisYear'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 140,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(12, (index) {
                final value = index < monthlyData.length ? monthlyData[index] : 0;
                final ratio = value / safeMax;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (value > 0)
                          Text(
                            '$value',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(fontSize: 9),
                          ),
                        const SizedBox(height: 4),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 600),
                          curve: Curves.easeOutCubic,
                          height: 4 + (ratio * 90).clamp(4, 90),
                          decoration: BoxDecoration(
                            color: (barColor ?? scheme.primary)
                                .withAlpha(((0.3 + ratio * 0.7).clamp(0.0, 1.0) * 255).round()),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          months[index],
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            fontSize: 9,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
