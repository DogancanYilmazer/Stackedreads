import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/localization/app_strings.dart';
import '../../../app/router/app_router.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/local_store.dart';
import '../../../shared/widgets/glass_panel.dart';
import '../../../shared/widgets/star_rating.dart';
import '../../../shared/widgets/holo_surface.dart';
import '../../../shared/widgets/skeletons.dart';
import '../../reader/data/download_service.dart';
import '../../shelves/data/models/user_book.dart';
import '../../shelves/presentation/shelf_provider.dart';
import '../data/models/book.dart';
import '../data/repositories/book_repository.dart';
import 'widgets/book_cover.dart';

class BookDetailScreen extends StatefulWidget {
  const BookDetailScreen({super.key, required this.book});

  final Book? book;

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  final _pageController = TextEditingController();
  final _notesController = TextEditingController();
  double _rating = 0;
  String? _draftBookId;
  int? _draftCurrentPage;
  double? _draftRating;
  String? _draftNotes;
  bool _downloading = false;
  bool _metadataLoading = true;
  UserBook? _lastSyncedUserBook;

  late Book _currentBook;
  Book get book => _currentBook;

  @override
  void initState() {
    super.initState();
    _currentBook = widget.book ?? Book.empty();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncDraftIfNeeded();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final enriched = await context
            .read<BookRepository>()
            .ensureMetadata(_currentBook);
        if (!mounted) return;

        final shelves = context.read<ShelfProvider>();
        final existing = shelves.userBookFor(enriched);
        final knownTotal = enriched.knownPageCount;
        if (existing != null && knownTotal > existing.totalPages) {
          await shelves.updateProgress(
            enriched,
            existing.currentPage,
            totalPages: knownTotal,
          );
        }

        if (!mounted) return;
        setState(() {
          _currentBook = enriched;
          _metadataLoading = false;
        });

        if (existing != null) {
          try {
            await LocalStore.instance.putBook(
              shelves.bookFor(enriched) ?? enriched,
            );
          } catch (e) {
            debugPrint('Failed to persist enriched book ${enriched.id}: $e');
          }
        }
      } catch (e) {
        debugPrint('Book detail metadata enrichment failed for ${_currentBook.id}: $e');
        if (mounted) setState(() => _metadataLoading = false);
      }
    });
  }

  @override
  void didUpdateWidget(covariant BookDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.book?.id != oldWidget.book?.id) {
      _currentBook = widget.book ?? Book.empty();
      _lastSyncedUserBook = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncDraftIfNeeded();
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _syncDraftIfNeeded() {
    if (!mounted) return;
    final shelves = context.read<ShelfProvider>();
    final userBook = shelves.userBookFor(_currentBook);
    if (identical(userBook, _lastSyncedUserBook)) return;
    _lastSyncedUserBook = userBook;
    _syncDraftFromUserBook(userBook);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final shelves = context.watch<ShelfProvider>();
    final storedBook = shelves.bookFor(book);
    final userBook = shelves.userBookFor(book);
    final readerBook = storedBook ?? book;
    final isFavorite = userBook?.isFavorite == true;
    final displayedTotalPages = _knownTotalPages(book, storedBook, userBook);

    return Scaffold(
      body: HoloSurface(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
        child: ListView(
          children: [
            Row(
              children: [
                IconButton.filledTonal(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.arrow_back),
                ),
                const Spacer(),
                if (book.source.isNotEmpty) Chip(label: Text(book.source)),
                IconButton.filledTonal(
                  onPressed: () => _shareBook(context),
                  icon: const Icon(Icons.share_outlined),
                  tooltip: s.t('shareBook'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            GlassPanel(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _metadataLoading
                      ? const SkeletonBookCover(width: 120, height: 178)
                      : BookCover(url: book.thumbnail, width: 120, height: 178),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _metadataLoading
                            ? const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Skeleton(width: double.infinity, height: 24),
                                  SizedBox(height: 8),
                                  Skeleton(width: 120, height: 16),
                                  SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Skeleton(width: 80, height: 32),
                                      SizedBox(width: 8),
                                      Skeleton(width: 60, height: 32),
                                    ],
                                  ),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    book.title,
                                    style: Theme.of(context).textTheme.headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.w900),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(book.authorLine),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      Chip(label: Text(s.t(book.categoryLabelKey))),
                                      if (displayedTotalPages > 0)
                                        Chip(
                                          label: Text(
                                            '$displayedTotalPages ${s.t('pages')}',
                                          ),
                                        ),
                                      if (book.publishedDate.isNotEmpty)
                                        Chip(label: Text(book.publishedDate)),
                                    ],
                                  ),
                                ],
                              ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => context.read<ShelfProvider>().addToShelf(
                    book,
                    ReadingShelf.wantToRead,
                  ),
                  icon: const Icon(Icons.bookmark_add_outlined),
                  label: Text(s.t('addWant')),
                ),
                FilledButton.icon(
                  onPressed: () => context.read<ShelfProvider>().addToShelf(
                    book,
                    ReadingShelf.currentlyReading,
                  ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(s.t('addCurrent')),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => context.read<ShelfProvider>().addToShelf(
                    book,
                    ReadingShelf.finished,
                  ),
                  icon: const Icon(Icons.done_all_rounded),
                  label: Text(s.t('markFinished')),
                ),
                if (book.id != Book.empty().id)
                  FilledButton.tonalIcon(
                    onPressed: () =>
                        context.read<ShelfProvider>().toggleFavorite(book),
                    icon: Icon(
                      isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                    ),
                    label: Text(
                      isFavorite ? s.t('unfavorite') : s.t('favorite'),
                    ),
                  ),
                if (book.id != Book.empty().id)
                  FilledButton.tonalIcon(
                    onPressed: _downloading ? null : () => _download(context),
                    icon: _downloading
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download_rounded),
                    label: Text(s.t('download')),
                  ),
                if (userBook?.hasLocalFile == true)
                  OutlinedButton.icon(
                    onPressed: () => context.push(
                      '/reader',
                      extra: ReaderArgs(book: readerBook, userBook: userBook!),
                    ),
                    icon: const Icon(Icons.chrome_reader_mode_outlined),
                    label: Text(s.t('reader')),
                  ),
              ],
            ),
            if (userBook != null) ...[
              const SizedBox(height: 16),
              GlassPanel(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(label: Text(s.t(userBook.shelf.labelKey))),
                    if (userBook.isFavorite)
                      Chip(label: Text(s.t('favorite'))),
                    Chip(
                      label: Text(
                        '${s.t('addedOn')}: ${_formatDate(userBook.addedAt)}',
                      ),
                    ),
                    if (userBook.lastReadAt != null)
                      Chip(
                        label: Text(
                          '${s.t('lastRead')}: ${_formatDate(userBook.lastReadAt!)}',
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            GlassPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('currentPage'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _pageController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(hintText: '0'),
                                 onChanged: (value) {
                                   // Remove leading zeros
                                   if (value.isNotEmpty && value.startsWith('0') && value.length > 1) {
                                     _pageController.text = value.replaceFirst(RegExp('^0+'), '');
                                   }
                                 },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        displayedTotalPages > 0 ? '$displayedTotalPages' : '-',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  if (userBook != null) ...[
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: userBook.progress,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            GlassPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.t('rating'), style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  InteractiveStarRating(
                    rating: _rating,
                    onChanged: (value) => setState(() => _rating = value),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _notesController,
                    minLines: 3,
                    maxLines: 6,
                    decoration: InputDecoration(labelText: s.t('notes')),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: () async {
                        final shelfProvider = context.read<ShelfProvider>();
                        await shelfProvider.updateProgress(
                          book,
                          int.tryParse(_pageController.text) ?? 0,
                          totalPages: displayedTotalPages > 0
                              ? displayedTotalPages
                              : null,
                        );
                        await shelfProvider.saveReview(
                          book,
                          rating: _rating,
                          notes: _notesController.text,
                        );
                      },
                      icon: const Icon(Icons.rate_review_outlined),
                      label: Text(s.t('saveAll')),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            GlassPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('synopsis'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _metadataLoading
                      ? const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Skeleton(width: double.infinity, height: 14),
                            SizedBox(height: 6),
                            Skeleton(width: double.infinity, height: 14),
                            SizedBox(height: 6),
                            Skeleton(width: double.infinity, height: 14),
                            SizedBox(height: 6),
                            Skeleton(width: 200, height: 14),
                          ],
                        )
                      : Text(
                          book.description.isEmpty
                              ? s.t('noSynopsis')
                              : book.description,
                        ),
                  const SizedBox(height: 12),
                  Text(
                    s.t('legalOnly'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _knownTotalPages(Book current, Book? stored, UserBook? userBook) {
    var total = current.knownPageCount;
    if (stored != null && stored.knownPageCount > total) {
      total = stored.knownPageCount;
    }
    if (userBook != null && userBook.totalPages > 1 && userBook.totalPages > total) {
      total = userBook.totalPages;
    }
    return total;
  }

  String _formatDate(DateTime value) {
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    return '$day.$month.${value.year}';
  }

  void _shareBook(BuildContext context) {
    final s = AppStrings.of(context);
    final text = '${s.t('shareBookText')}: "${book.title}" ${book.authorLine.isNotEmpty ? '— ${book.authorLine}' : ''}\n${book.infoLink.isNotEmpty ? book.infoLink : book.previewLink}';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${s.t('shareBook')} ✓')),
    );
  }

  void _syncDraftFromUserBook(UserBook? userBook) {
    final bookId = book.id;
    if (userBook == null) {
      if (_draftBookId == bookId) return;
      _pageController.clear();
      _notesController.clear();
      _rating = 0;
      _draftBookId = bookId;
      _draftCurrentPage = null;
      _draftRating = null;
      _draftNotes = null;
      return;
    }

    if (_draftBookId == bookId &&
        _draftCurrentPage == userBook.currentPage &&
        _draftRating == userBook.rating &&
        _draftNotes == userBook.notes) {
      return;
    }

    _pageController.text = '${userBook.currentPage}';
    _notesController.text = userBook.notes;
    _rating = userBook.rating;
    _draftBookId = bookId;
    _draftCurrentPage = userBook.currentPage;
    _draftRating = userBook.rating;
    _draftNotes = userBook.notes;
  }

  Future<void> _download(BuildContext context) async {
    setState(() => _downloading = true);
    try {
      final result = await DownloadService(
        context.read<ApiClient>(),
      ).download(book);
      await context.read<ShelfProvider>().markDownloaded(
        book,
        result.path,
        result.fileType,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Downloaded ${result.fileType.toUpperCase()}'),
          ),
        );
      }
    } on DownloadException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }
}
