import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/localization/app_strings.dart';
import '../../../shared/widgets/glass_panel.dart';
import '../../../shared/widgets/star_rating.dart';
import '../../../shared/widgets/holo_surface.dart';
import '../../../shared/widgets/progress_orb.dart';
import '../../goals/presentation/goal_provider.dart';
import '../../shelves/data/models/user_book.dart';
import '../../shelves/presentation/shelf_provider.dart';
import '../data/reading_stats.dart';
import 'widgets/monthly_reading_chart.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final shelves = context.watch<ShelfProvider>();
    final goal = context.watch<GoalProvider>().goal;
    final stats = ReadingStats.fromBooks(
      shelves.userBooks,
      readingSessions: shelves.readingSessions,
    );
    final yearlyProgress = goal.yearlyBookTarget <= 0
        ? 0.0
        : stats.booksCompletedThisYear / goal.yearlyBookTarget;
    final pagesProgress = goal.dailyPageTarget <= 0
        ? 0.0
        : stats.pagesReadToday / goal.dailyPageTarget;

    return HoloSurface(
      child: ListView(
        children: [
          Text(
            s.t('stats'),
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 14),
          GlassPanel(
            child: Wrap(
              spacing: 24,
              runSpacing: 18,
              children: [
                ProgressOrb(
                  value: yearlyProgress,
                  label: s.t('yearlyTarget'),
                  center:
                      '${stats.booksCompletedThisYear}/${goal.yearlyBookTarget}',
                ),
                ProgressOrb(
                  value: pagesProgress,
                  label: s.t('pagesToday'),
                  center: '${stats.pagesReadToday}/${goal.dailyPageTarget}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _StatTile(
            label: s.t('pagesToday'),
            value: '${stats.pagesReadToday}',
            icon: Icons.today_rounded,
          ),
          _StatTile(
            label: s.t('readingStreak'),
            value: '${stats.readingStreakDays}',
            suffix: s.t('streakDays'),
            icon: Icons.local_fire_department_rounded,
          ),
          _StatTile(
            label: s.t('booksThisYear'),
            value: '${stats.booksCompletedThisYear}',
            icon: Icons.done_all_rounded,
          ),
          _StatTile(
            label: s.t('monthlyTarget'),
            value: '${goal.monthlyBookTarget}',
            icon: Icons.calendar_month_rounded,
          ),
          _StatTile(
            label: s.t('averageRating'),
            valueWidget: StarRating(
              rating: stats.averageRating,
              starSize: 18,
              showValue: true,
            ),
            icon: Icons.star_rounded,
          ),
          _StatTile(
            label: s.t('currentlyReading'),
            value: '${stats.currentlyReading}',
            icon: Icons.chrome_reader_mode_outlined,
          ),
          _StatTile(
            label: s.t('favoriteBooks'),
            value: '${stats.favoriteCount}',
            icon: Icons.favorite_rounded,
          ),
          _StatTile(
            label: s.t('libraryCount'),
            value: '${stats.libraryCount}',
            icon: Icons.local_library_rounded,
          ),
          _StatTile(
            label: s.t('finished'),
            value: '${stats.finishedAllTime}',
            icon: Icons.flag_rounded,
          ),
          const SizedBox(height: 16),
          MonthlyReadingChart(
            monthlyData: _monthlyFinishedCounts(shelves.userBooks),
          ),
        ],
      ),
    );
  }
}

List<int> _monthlyFinishedCounts(List<UserBook> books) {
  final now = DateTime.now();
  final counts = List<int>.filled(12, 0);
  for (final book in books) {
    if (book.shelf != ReadingShelf.finished) continue;
    final finished = book.finishedAt;
    if (finished == null) continue;
    if (finished.year == now.year) {
      counts[finished.month - 1]++;
    }
  }
  return counts;
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    this.value,
    this.valueWidget,
    required this.icon,
    this.suffix,
  }) : assert(value != null || valueWidget != null, 'value or valueWidget must be provided');

  final String label;
  final String? value;
  final Widget? valueWidget;
  final String? suffix;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassPanel(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, color: scheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (valueWidget != null)
                  valueWidget!
                else
                  Text(
                    value!,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                if (suffix != null)
                  Text(
                    suffix!,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
