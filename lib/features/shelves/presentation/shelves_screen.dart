import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/localization/app_strings.dart';
import '../../../shared/widgets/glass_panel.dart';
import '../../../shared/widgets/holo_surface.dart';
import '../../books/data/models/book.dart';
import '../../books/presentation/widgets/book_card.dart';
import '../../settings/presentation/settings_provider.dart';
import '../data/models/user_book.dart';
import 'shelf_provider.dart';
import 'widgets/reorderable_book_list.dart';

class ShelvesScreen extends StatelessWidget {
  const ShelvesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final shelves = context.watch<ShelfProvider>();
    return DefaultTabController(
      length: ReadingShelf.values.length + 1,
      child: HoloSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.t('shelves'),
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 14),

            GlassPanel(
              padding: const EdgeInsets.all(6),
              child: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                tabs: [
                  Tab(
                    height: 64,
                    child: _ShelfTabLabel(
                      icon: Icons.favorite_rounded,
                      title: s.t('favorites'),
                      subtitle: s.t('favoritesDesc'),
                      count: shelves.favoritePairs.length,
                    ),
                  ),
                  ...ReadingShelf.values.map(
                    (shelf) => Tab(
                      height: 64,
                      child: _ShelfTabLabel(
                        icon: _iconForShelf(shelf),
                        title: s.t(shelf.labelKey),
                        subtitle: s.t(_descriptionKeyForShelf(shelf)),
                        count: shelves.byShelf(shelf).length,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: TabBarView(
                children: [
                  _ShelfSection(
                    icon: Icons.favorite_rounded,
                    title: s.t('favorites'),
                    description: s.t('favoritesDesc'),
                    pairs: shelves.favoritePairs,
                    emptyText: s.t('noFavorites'),
                    emptyIcon: Icons.favorite_border_rounded,
                    onDismissed: (pair) =>
                        context.read<ShelfProvider>().toggleFavorite(pair.$1),
                  ),
                  ...ReadingShelf.values.map(
                    (shelf) => _ShelfSection(
                      icon: _iconForShelf(shelf),
                      title: s.t(shelf.labelKey),
                      description: s.t(_descriptionKeyForShelf(shelf)),
                      pairs: shelves.pairedByShelf(shelf),
                      emptyText: s.t('emptyShelf'),
                      emptyIcon: Icons.library_books_outlined,
                      onDismissed: (pair) =>
                          context.read<ShelfProvider>().remove(pair.$2.bookId),
                    ),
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

class _OverviewCard extends StatefulWidget {
  const _OverviewCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  State<_OverviewCard> createState() => _OverviewCardState();
}

class _OverviewCardState extends State<_OverviewCard> {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 154,
      child: Padding(
        padding: const EdgeInsets.only(right: 10),
        child: GlassPanel(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: scheme.primary.withAlpha((.12 * 255).round()),
                child: Icon(widget.icon, color: scheme.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      widget.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShelfTabLabel extends StatelessWidget {
  const _ShelfTabLabel({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.count,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 172,
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _CountPill(count: count),
        ],
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$count',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: scheme.onPrimaryContainer,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _ShelfSection extends StatelessWidget {
  const _ShelfSection({
    required this.icon,
    required this.title,
    required this.description,
    required this.pairs,
    required this.emptyText,
    required this.emptyIcon,
    required this.onDismissed,
  });

  final IconData icon;
  final String title;
  final String description;
  final List<(Book, UserBook)> pairs;
  final String emptyText;
  final IconData emptyIcon;
  final ValueChanged<(Book, UserBook)> onDismissed;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ShelfInfoBanner(
          icon: icon,
          title: title,
          description: description,
          count: pairs.length,
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _BookPairsList(
            pairs: pairs,
            emptyText: emptyText,
            emptyIcon: emptyIcon,
            onDismissed: onDismissed,
          ),
        ),
      ],
    );
  }
}

class _ShelfInfoBanner extends StatelessWidget {
  const _ShelfInfoBanner({
    required this.icon,
    required this.title,
    required this.description,
    required this.count,
  });

  final IconData icon;
  final String title;
  final String description;
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassPanel(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: scheme.primary.withAlpha((.12 * 255).round()),
            child: Icon(icon, color: scheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _CountPill(count: count),
        ],
      ),
    );
  }
}

enum _ShelfSort { updated, added, title, author, progress }

extension _ShelfSortX on _ShelfSort {
  String get labelKey {
    switch (this) {
      case _ShelfSort.updated:
        return 'sortUpdated';
      case _ShelfSort.added:
        return 'sortAdded';
      case _ShelfSort.title:
        return 'sortTitle';
      case _ShelfSort.author:
        return 'sortAuthor';
      case _ShelfSort.progress:
        return 'sortProgress';
    }
  }
}

class _BookPairsList extends StatefulWidget {
  const _BookPairsList({
    required this.pairs,
    required this.emptyText,
    required this.emptyIcon,
    required this.onDismissed,
  });

  final List<(Book, UserBook)> pairs;
  final String emptyText;
  final IconData emptyIcon;
  final ValueChanged<(Book, UserBook)> onDismissed;

  @override
  State<_BookPairsList> createState() => _BookPairsListState();
}

class _BookPairsListState extends State<_BookPairsList> {
  static const _allCategoryKey = 'allCategories';

  String _selectedCategory = _allCategoryKey;
  _ShelfSort _sort = _ShelfSort.updated;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final gridView = context.watch<SettingsProvider>().gridView;
    final categories = widget.pairs
        .map((pair) => pair.$1.categoryLabelKey)
        .toSet()
        .toList()
      ..sort((a, b) => s.t(a).compareTo(s.t(b)));
    final selectedCategory = categories.contains(_selectedCategory)
        ? _selectedCategory
        : _allCategoryKey;
    final visiblePairs = _sortPairs(
      selectedCategory == _allCategoryKey
          ? widget.pairs
          : widget.pairs
              .where((pair) => pair.$1.categoryLabelKey == selectedCategory)
              .toList(),
    );

    if (widget.pairs.isEmpty) {
      return _EmptyPanel(text: widget.emptyText, icon: widget.emptyIcon);
    }

    return Column(
      children: [
        _ShelfControls(
          categories: categories,
          selectedCategory: selectedCategory,
          sort: _sort,
          visibleCount: visiblePairs.length,
          totalCount: widget.pairs.length,
          onCategoryChanged: (category) {
            setState(() => _selectedCategory = category);
          },
          onSortChanged: (sort) {
            setState(() => _sort = sort);
          },
        ),
        const SizedBox(height: 12),
        Expanded(
          child: visiblePairs.isEmpty
              ? _EmptyPanel(
                  text: s.t('noBooksInCategory'),
                  icon: Icons.category_outlined,
                )
              : gridView
                  ? _GridPairsList(pairs: visiblePairs)
                  : ReorderableBookList(
                      pairs: visiblePairs,
                      onDismissed: widget.onDismissed,
                      onReorder: (oldIndex, newIndex) {
                        final provider = context.read<ShelfProvider>();
                        provider.reorderInShelf(oldIndex, newIndex, visiblePairs);
                      },
                    ),
        ),
      ],
    );
  }

  List<(Book, UserBook)> _sortPairs(List<(Book, UserBook)> pairs) {
    final out = [...pairs];
    switch (_sort) {
      case _ShelfSort.updated:
        out.sort((a, b) => _lastTouched(b.$2).compareTo(_lastTouched(a.$2)));
        break;
      case _ShelfSort.added:
        out.sort((a, b) => b.$2.addedAt.compareTo(a.$2.addedAt));
        break;
      case _ShelfSort.title:
        out.sort((a, b) => a.$1.title.toLowerCase().compareTo(
              b.$1.title.toLowerCase(),
            ));
        break;
      case _ShelfSort.author:
        out.sort((a, b) => a.$1.authorLine.toLowerCase().compareTo(
              b.$1.authorLine.toLowerCase(),
            ));
        break;
      case _ShelfSort.progress:
        out.sort((a, b) => b.$2.progress.compareTo(a.$2.progress));
        break;
    }
    return out;
  }

  DateTime _lastTouched(UserBook book) => book.lastReadAt ?? book.updatedAt;
}

class _ShelfControls extends StatelessWidget {
  const _ShelfControls({
    required this.categories,
    required this.selectedCategory,
    required this.sort,
    required this.visibleCount,
    required this.totalCount,
    required this.onCategoryChanged,
    required this.onSortChanged,
  });

  final List<String> categories;
  final String selectedCategory;
  final _ShelfSort sort;
  final int visibleCount;
  final int totalCount;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<_ShelfSort> onSortChanged;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final scheme = Theme.of(context).colorScheme;
    return GlassPanel(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.category_outlined, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Text(
                s.t('categories'),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              Text(
                '$visibleCount/$totalCount',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(s.t('allCategories')),
                    selected: selectedCategory == _BookPairsListState._allCategoryKey,
                    onSelected: (_) =>
                        onCategoryChanged(_BookPairsListState._allCategoryKey),
                  ),
                ),
                ...categories.map(
                  (category) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s.t(category)),
                      selected: selectedCategory == category,
                      onSelected: (_) => onCategoryChanged(category),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                s.t('sortBy'),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              DropdownButtonHideUnderline(
                child: DropdownButton<_ShelfSort>(
                  value: sort,
                  borderRadius: BorderRadius.circular(8),
                  onChanged: (value) {
                    if (value != null) onSortChanged(value);
                  },
                  items: _ShelfSort.values
                      .map(
                        (value) => DropdownMenuItem<_ShelfSort>(
                          value: value,
                          child: Text(s.t(value.labelKey)),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GridPairsList extends StatelessWidget {
  const _GridPairsList({required this.pairs});

  final List<(Book, UserBook)> pairs;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 178,
        mainAxisExtent: 236,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: pairs.length,
      itemBuilder: (context, index) {
        final pair = pairs[index];
        return BookCard(
          book: pair.$1,
          userBook: pair.$2,
          compact: true,
          onTap: () => context.push('/book', extra: pair.$1),
        );
      },
    );
  }
}



class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 42,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

IconData _iconForShelf(ReadingShelf shelf) {
  switch (shelf) {
    case ReadingShelf.wantToRead:
      return Icons.bookmark_add_rounded;
    case ReadingShelf.currentlyReading:
      return Icons.menu_book_rounded;
    case ReadingShelf.finished:
      return Icons.task_alt_rounded;
    case ReadingShelf.downloaded:
      return Icons.download_done_rounded;
  }
}

String _descriptionKeyForShelf(ReadingShelf shelf) {
  switch (shelf) {
    case ReadingShelf.wantToRead:
      return 'wantToReadDesc';
    case ReadingShelf.currentlyReading:
      return 'currentlyReadingDesc';
    case ReadingShelf.finished:
      return 'finishedDesc';
    case ReadingShelf.downloaded:
      return 'downloadedDesc';
  }
}
