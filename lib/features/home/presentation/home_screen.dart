import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/localization/app_strings.dart';
import '../../../shared/widgets/glass_panel.dart';
import '../../../shared/widgets/star_rating.dart';
import '../../../shared/widgets/holo_surface.dart';
import '../../../shared/widgets/progress_orb.dart';
import '../../../shared/widgets/section_header.dart';
import '../../../shared/widgets/skeletons.dart';
import '../../books/data/models/book.dart';
import '../../books/presentation/book_search_provider.dart';
import '../../books/presentation/widgets/book_card.dart';
import '../../goals/presentation/goal_provider.dart';
import 'widgets/quote_of_the_day.dart';
import '../../settings/presentation/settings_provider.dart';
import '../../shelves/data/models/user_book.dart';
import '../../shelves/presentation/shelf_provider.dart';
import '../../stats/data/reading_stats.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _recommendationSignature = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(() => context.read<BookSearchProvider>().loadHomeFeeds());
    Future.microtask(() {
      if (!mounted) return;
      final shelves = context.read<ShelfProvider>();
      final authors = _topValues(
        shelves.books.expand((book) => book.authors),
      );
      final categories = _topValues(
        shelves.books.expand((book) => book.categories),
      );
      _queueRecommendations(authors: authors, categories: categories);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final search = context.watch<BookSearchProvider>();
    final shelves = context.watch<ShelfProvider>();
    final goal = context.select((GoalProvider p) => p.goal);
    final showHeroBanner = context.select((SettingsProvider p) => p.showHeroBanner);
    final gridView = context.select((SettingsProvider p) => p.gridView);
    final stats = ReadingStats.fromBooks(
      shelves.userBooks,
      readingSessions: shelves.readingSessions,
    );
    final booksCompletedThisMonth = _booksCompletedThisMonth(shelves.userBooks);
    final progress = goal.yearlyBookTarget == 0
        ? 0.0
        : stats.booksCompletedThisYear / goal.yearlyBookTarget;
    final monthlyProgress = goal.monthlyBookTarget == 0
      ? 0.0
      : booksCompletedThisMonth / goal.monthlyBookTarget;
    final recommendationAuthors = _topValues(
      shelves.books.expand((book) => book.authors),
    );
    final recommendationCategories = _topValues(
      shelves.books.expand((book) => book.categories),
    );

    return HoloSurface(
      child: RefreshIndicator(
        onRefresh: () => _refreshHome(
          context,
          authors: recommendationAuthors,
          categories: recommendationCategories,
        ),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _HomeTopBar(
              title: s.t('appName'),
              dailyTarget: s.t('loginTitle'),
              onProfile: () => context.push('/profile'),
            ),
            if (showHeroBanner)
              _HomeSummary(
                progress: progress,
                monthlyProgress: monthlyProgress,
                progressCenter:
                    '${stats.booksCompletedThisYear}/${goal.yearlyBookTarget}',
                monthlyCenter:
                    '$booksCompletedThisMonth/${goal.monthlyBookTarget}',
                progressLabel: s.t('yearlyTarget'),
                monthlyLabel: s.t('monthlyTarget'),
                pagesToday: '${stats.pagesReadToday}',
                booksThisYear: '${stats.booksCompletedThisYear}',
                pagesRead: '${stats.pagesRead}',
                averageRating: stats.averageRating.toStringAsFixed(1),
                onSearch: () => context.push('/search'),
                onShelves: () => context.push('/shelves'),
                searchLabel: s.t('search'),
                shelvesLabel: s.t('shelves'),
              ),
            const SizedBox(height: 18),
            SectionHeader(title: s.t('continueReading')),
            if (shelves.currentlyReadingPairs.isEmpty)
              _EmptyStrip(
                text: s.t('emptyShelf'),
                icon: Icons.auto_stories_outlined,
              )
            else
              _HorizontalBooks(
                pairs: shelves.currentlyReadingPairs,
                onTap: (book) => context.push('/book', extra: book),
                compact: gridView,
              ),
            if (shelves.favoritePairs.isNotEmpty) ...[
              SectionHeader(title: s.t('favoriteBooks')),
              _HorizontalBooks(
                pairs: shelves.favoritePairs,
                onTap: (book) => context.push('/book', extra: book),
                compact: gridView,
              ),
            ],
            SectionHeader(title: s.t('personalRecommendations')),
            if (search.recommendationsLoading && search.recommendations.isEmpty)
              SkeletonHorizontalBooks(compact: gridView)
            else if (search.recommendations.isNotEmpty)
              _HorizontalBooks.fromBooks(
                search.recommendations,
                context,
                compact: gridView,
              )
            else
              const SizedBox.shrink(),
            SectionHeader(title: s.t('topBooks')),
            if (search.homeLoading && search.topBooks.isEmpty)
              SkeletonHorizontalBooks(compact: gridView)
            else
              _HorizontalBooks.fromBooks(
                search.topBooks,
                context,
                compact: gridView,
              ),
            SectionHeader(title: s.t('upcomingBooks')),
            if (search.homeLoading && search.upcomingBooks.isEmpty)
              SkeletonHorizontalBooks(compact: gridView)
            else
              _HorizontalBooks.fromBooks(
                search.upcomingBooks,
                context,
                compact: gridView,
              ),
            SectionHeader(title: s.t('publicDomain')),
            if (search.homeLoading && search.publicDomainBooks.isEmpty)
              SkeletonHorizontalBooks(compact: gridView)
            else
              _HorizontalBooks.fromBooks(
                search.publicDomainBooks,
                context,
                compact: gridView,
              ),
            const SizedBox(height: 18),
            const QuoteOfTheDay(),
            if (search.homeError != null) ...[
              const SizedBox(height: 16),
              GlassPanel(child: Text(search.homeError!)),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _refreshHome(
    BuildContext context, {
    required List<String> authors,
    required List<String> categories,
  }) async {
    final search = context.read<BookSearchProvider>();
    await search.loadHomeFeeds(forceRefresh: true);
    if (authors.isNotEmpty || categories.isNotEmpty) {
      await search.loadPersonalRecommendations(
        authors: authors,
        categories: categories,
        forceRefresh: true,
      );
    }
  }

  void _queueRecommendations({
    required List<String> authors,
    required List<String> categories,
  }) {
    final signature = [...authors, ...categories].join('|').toLowerCase();
    if (signature.isEmpty || signature == _recommendationSignature) return;
    _recommendationSignature = signature;
    Future.microtask(() {
      if (!mounted) return;
      context.read<BookSearchProvider>().loadPersonalRecommendations(
        authors: authors,
        categories: categories,
      );
    });
  }

  List<String> _topValues(Iterable<String> values, {int limit = 4}) {
    final counts = <String, int>{};
    final original = <String, String>{};
    for (final value in values) {
      final clean = value.trim();
      if (clean.isEmpty) continue;
      final key = clean.toLowerCase();
      counts[key] = (counts[key] ?? 0) + 1;
      original.putIfAbsent(key, () => clean);
    }
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.take(limit).map((entry) => original[entry.key]!).toList();
  }

  int _booksCompletedThisMonth(List<UserBook> books) {
    final now = DateTime.now();
    return books
        .where(
          (book) =>
              book.shelf == ReadingShelf.finished &&
              book.finishedAt?.year == now.year &&
              book.finishedAt?.month == now.month,
        )
        .length;
  }
}

class _HomeTopBar extends StatelessWidget {
  const _HomeTopBar({
    required this.title,
    required this.dailyTarget,
    required this.onProfile,
  });

  final String title;
  final String dailyTarget;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.auto_stories_rounded, color: scheme.onPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 2),
                Text(
                  dailyTarget,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeSummary extends StatelessWidget {
  const _HomeSummary({
    required this.progress,
    required this.monthlyProgress,
    required this.progressCenter,
    required this.monthlyCenter,
    required this.progressLabel,
    required this.monthlyLabel,
    required this.pagesToday,
    required this.booksThisYear,
    required this.pagesRead,
    required this.averageRating,
    required this.onSearch,
    required this.onShelves,
    required this.searchLabel,
    required this.shelvesLabel,
  });

  final double progress;
  final double monthlyProgress;
  final String progressCenter;
  final String monthlyCenter;
  final String progressLabel;
  final String monthlyLabel;
  final String pagesToday;
  final String booksThisYear;
  final String pagesRead;
  final String averageRating;
  final VoidCallback onSearch;
  final VoidCallback onShelves;
  final String searchLabel;
  final String shelvesLabel;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              Wrap(
                spacing: 18,
                runSpacing: 14,
                children: [
                  ProgressOrb(
                    value: progress,
                    label: progressLabel,
                    center: progressCenter,
                  ),
                  ProgressOrb(
                    value: monthlyProgress,
                    label: monthlyLabel,
                    center: monthlyCenter,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Chip(label: Text('$pagesToday ${AppStrings.of(context).t('pagesToday')}')),
                  Chip(label: Text('$booksThisYear ${AppStrings.of(context).t('booksThisYear')}')),
                  Chip(label: Text('$pagesRead ${AppStrings.of(context).t('pagesRead')}')),
                  Chip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${AppStrings.of(context).t('averageRating')}: '),
                        StarRating(
                          rating: double.tryParse(averageRating) ?? 0,
                          starSize: 14,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HorizontalBooks extends StatelessWidget {
  const _HorizontalBooks({
    required this.pairs,
    required this.onTap,
    required this.compact,
  });

  factory _HorizontalBooks.fromBooks(
    List<Book> books,
    BuildContext context, {
    bool compact = true,
  }) {
    final shelves = context.read<ShelfProvider>();
    return _HorizontalBooks(
      pairs: books
          .map<(Book, UserBook?)>((book) => (book, shelves.userBookFor(book)))
          .toList(),
      onTap: (book) => context.push('/book', extra: book),
      compact: compact,
    );
  }

  final List<(Book, UserBook?)> pairs;
  final void Function(Book book) onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: compact ? 260 : 420,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: pairs.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final pair = pairs[index];
          return SizedBox(
            width: compact ? 154 : 328,
            child: BookCard(
              book: pair.$1,
              userBook: pair.$2,
              compact: compact,
              onTap: () => onTap(pair.$1),
            ),
          );
        },
      ),
    );
  }
}

class _EmptyStrip extends StatelessWidget {
  const _EmptyStrip({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassPanel(
      child: Row(
        children: [
          Icon(icon, color: scheme.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
