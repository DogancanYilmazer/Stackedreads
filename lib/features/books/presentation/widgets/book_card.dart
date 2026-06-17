import 'package:flutter/material.dart';

import '../../../../app/localization/app_strings.dart';
import '../../../../shared/widgets/glass_panel.dart';
import '../../../books/data/models/book.dart';
import '../../../shelves/data/models/user_book.dart';
import 'book_cover.dart';

class BookCard extends StatelessWidget {
  const BookCard({
    super.key,
    required this.book,
    this.userBook,
    this.onTap,
    this.compact = false,
  });

  final Book book;
  final UserBook? userBook;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (compact) {
      return SizedBox(
        width: 154,
        child: GlassPanel(
          onTap: onTap,
          padding: const EdgeInsets.all(10),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: BookCover(url: book.thumbnail, width: 98, height: 144),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    book.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    book.authorLine,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (userBook != null) ...[
                    const Spacer(),
                    LinearProgressIndicator(
                      value: userBook!.progress,
                      minHeight: 5,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ],
                ],
              ),
              if (userBook?.isFavorite == true)
                Positioned(
                  top: 2,
                  right: 2,
                  child: Icon(
                    Icons.favorite_rounded,
                    size: 18,
                    color: scheme.primary,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return GlassPanel(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BookCover(url: book.thumbnail, width: 76, height: 112),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        book.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    if (userBook?.isFavorite == true) ...[
                      const SizedBox(width: 8),
                      Icon(
                        Icons.favorite_rounded,
                        size: 20,
                        color: scheme.primary,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  book.authorLine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _Chip(label: AppStrings.of(context).t(book.categoryLabelKey)),
                    if (book.knownPageCount > 0)
                      _Chip(
                        label:
                            '${book.knownPageCount} ${AppStrings.of(context).t('pages')}',
                      ),
                    if (book.canDownload)
                      _Chip(label: AppStrings.of(context).t('downloadable')),
                    if (userBook?.isFavorite == true)
                      _Chip(label: AppStrings.of(context).t('favorite')),
                  ],
                ),
                if (userBook != null) ...[
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: userBook!.progress,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${(userBook!.progress * 100).round()}%',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: scheme.primary.withAlpha((.12 * 255).round()),
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(
          context,
        ).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}
