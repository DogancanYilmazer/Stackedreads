import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/glass_panel.dart';
import '../../../books/data/models/book.dart';
import '../../../books/presentation/widgets/book_card.dart';
import '../../data/models/user_book.dart';

class ReorderableBookList extends StatelessWidget {
  const ReorderableBookList({
    super.key,
    required this.pairs,
    required this.onDismissed,
    required this.onReorder,
  });

  final List<(Book, UserBook)> pairs;
  final ValueChanged<(Book, UserBook)> onDismissed;
  final void Function(int oldIndex, int newIndex) onReorder;

  @override
  Widget build(BuildContext context) {
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      itemCount: pairs.length,
      onReorder: onReorder,
      proxyDecorator: (child, index, animation) {
        return AnimatedBuilder(
          animation: animation,
          builder: (context, child) {
            return Material(
              elevation: 6,
              borderRadius: BorderRadius.circular(8),
              color: Colors.transparent,
              child: child,
            );
          },
          child: child,
        );
      },
      itemBuilder: (context, index) {
        final pair = pairs[index];
        final key = ValueKey('${pair.$2.bookId}_${pair.$2.updatedAt.toIso8601String()}_$index');
        return Padding(
          key: key,
          padding: const EdgeInsets.only(bottom: 12),
          child: Dismissible(
            key: ValueKey('dismiss_${pair.$2.bookId}_$index'),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 24),
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.error.withAlpha((.18 * 255).round()),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.delete_outline),
            ),
            onDismissed: (_) => onDismissed(pair),
            child: GlassPanel(
              padding: EdgeInsets.zero,
              child: Row(
                children: [
                  Expanded(
                    child: BookCard(
                      book: pair.$1,
                      userBook: pair.$2,
                      onTap: () => context.push('/book', extra: pair.$1),
                    ),
                  ),
                  ReorderableDragStartListener(
                    index: index,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(
                        Icons.drag_handle_rounded,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
