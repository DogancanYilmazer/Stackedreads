import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/localization/app_strings.dart';
import '../../../shared/widgets/glass_panel.dart';
import '../../../shared/widgets/holo_surface.dart';
import '../../../shared/widgets/skeletons.dart';
import '../../settings/presentation/settings_provider.dart';
import '../../shelves/presentation/shelf_provider.dart';
import '../../books/data/models/book.dart';
import 'book_search_provider.dart';
import 'widgets/book_card.dart';
import 'widgets/search_filters.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => context.read<BookSearchProvider>().loadSearchHistory(),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final provider = context.watch<BookSearchProvider>();
    final locale = context.watch<SettingsProvider>().localeCode;

    return HoloSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                s.t('search'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (provider.totalItems > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '${provider.totalItems} ${s.t('results')}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(context, locale),
                  decoration: InputDecoration(
                    hintText: s.t('searchHint'),
                    prefixIcon: const Icon(Icons.search),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              IconButton.filledTonal(
                onPressed: () => context.push('/scanner'),
                icon: const Icon(Icons.qr_code_scanner),
                tooltip: s.t('scanner'),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: provider.searchLoading
                    ? null
                    : () => _search(context, locale),
                icon: provider.searchLoading
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.search),
                label: Text(s.t('search')),
              ),
            ],
          ),
          SearchFilters(
            yearFilter: provider.yearFilter,
            langFilter: provider.langFilter,
            categoryFilter: provider.categoryFilter,
            onChanged: (year, lang, category) {
              provider.setFilters(year: year, lang: lang, category: category);
            },
            onClear: provider.clearFilters,
          ),
          if (provider.recentQueries.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    s.t('recentSearches'),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: provider.clearSearchHistory,
                  child: Text(s.t('clearHistory')),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: provider.recentQueries
                  .map(
                    (query) => ActionChip(
                      avatar: const Icon(Icons.history_rounded, size: 18),
                      label: Text(query),
                      onPressed: () => _search(context, locale, query),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (provider.error != null) ...[
            const SizedBox(height: 14),
            GlassPanel(child: Text(provider.error!)),
          ],
          const SizedBox(height: 18),
          if (provider.searchLoading && provider.results.isEmpty)
            const Expanded(child: SkeletonList(itemCount: 6))
          else
            Expanded(
              child: provider.results.isEmpty
                  ? _SearchEmptyState(text: s.t('searchHint'))
                  : _GroupedSearchResults(books: provider.results),
            ),
        ],
      ),
    );
  }

  Future<void> _search(
    BuildContext context,
    String locale, [
    String? query,
  ]) async {
    final value = query ?? _controller.text;
    if (query != null) {
      _controller.text = query;
      _controller.selection = TextSelection.collapsed(offset: query.length);
    }
    await context.read<BookSearchProvider>().search(
      value,
      languageCode: locale,
    );
  }
}

class _GroupedSearchResults extends StatelessWidget {
  const _GroupedSearchResults({required this.books});

  final List<Book> books;

  @override
  Widget build(BuildContext context) {
    final shelves = context.read<ShelfProvider>();
    final grouped = <String, List<Book>>{};
    for (final book in books) {
      grouped.putIfAbsent(book.source, () => <Book>[]).add(book);
    }

    const sourceOrder = ['google_books', 'open_library', 'dbooks', 'gutendex'];
    final orderedSources = [
      ...sourceOrder,
      ...grouped.keys.where((source) => !sourceOrder.contains(source)),
    ];
    final widgets = <Widget>[];

    for (final source in orderedSources) {
      final items = grouped[source];
      if (items == null || items.isEmpty) continue;

      if (widgets.isNotEmpty) {
        widgets.add(const SizedBox(height: 16));
      }

      widgets.add(
        _SourceHeader(title: _sourceLabel(source), count: items.length),
      );
      widgets.add(const SizedBox(height: 10));

      for (var index = 0; index < items.length; index++) {
        final book = items[index];
        widgets.add(
          Padding(
            padding: EdgeInsets.only(bottom: index == items.length - 1 ? 0 : 12),
            child: BookCard(
              book: book,
              userBook: shelves.userBookFor(book),
              onTap: () => context.push('/book', extra: book),
            ),
          ),
        );
      }
    }

    return ListView.builder(
      itemCount: widgets.length,
      itemBuilder: (context, index) => widgets[index],
    );
  }
}

String _sourceLabel(String source) {
  switch (source) {
    case 'google_books':
      return 'Google Books';
    case 'open_library':
      return 'Open Library';
    case 'dbooks':
      return 'DBooks';
    case 'gutendex':
      return 'Gutendex';
    default:
      return source;
  }
}

class _SourceHeader extends StatelessWidget {
  const _SourceHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
        ),
        Chip(
          label: Text('$count'),
          side: BorderSide(
            color: scheme.primary.withAlpha((.16 * 255).round()),
          ),
        ),
      ],
    );
  }
}

class _SearchEmptyState extends StatelessWidget {
  const _SearchEmptyState({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassPanel(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.manage_search_rounded, size: 44, color: scheme.primary),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
