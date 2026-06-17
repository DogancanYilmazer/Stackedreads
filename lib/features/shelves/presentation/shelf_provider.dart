import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../core/firebase/firebase_bootstrap.dart';
import '../../../core/storage/local_store.dart';
import '../../auth/presentation/auth_provider.dart' as app_auth;
import '../../books/data/models/book.dart';
import '../../books/data/repositories/book_repository.dart';
import '../../firebase_sync/data/firebase_sync_service.dart';
import '../data/models/user_book.dart';
import '../data/repositories/shelf_repository.dart';

class ShelfProvider extends ChangeNotifier {
  ShelfProvider(
    this._repository,
    this._authProvider,
    this._bookRepository, {
    FirebaseSyncService? syncService,
  }) : _syncService = syncService ?? FirebaseSyncService() {
    _authProvider.addListener(_handleAuthChanged);
    Future.microtask(_handleAuthChanged);
  }

  final ShelfRepository _repository;
  final app_auth.AuthProvider _authProvider;
  final BookRepository _bookRepository;
  final FirebaseSyncService _syncService;
  bool _remoteSyncInProgress = false;
  bool _disposed = false;
  final Set<String> _pageCountLookupAttempted = {};

  List<UserBook> _userBooks = [];
  List<Book> _books = [];
  List<Map<String, dynamic>> _readingSessions = [];

  List<UserBook> get userBooks => List.unmodifiable(_userBooks);
  List<Book> get books => List.unmodifiable(_books);
  List<Map<String, dynamic>> get readingSessions =>
      List.unmodifiable(_readingSessions);

  Future<void> load() async {
    _userBooks = _repository.allUserBooks();
    _books = _repository.allBooks();
    await _enrichMissingPageCounts();
    await _normalizeLoadedUserBooks();
    _readingSessions = _repository.readingSessions();
    if (!_disposed) notifyListeners();
    await _syncRemoteBooksIfNeeded();
  }

  /// Lightweight reload for use after local mutations.
  /// Skips expensive API enrichment to avoid blocking the UI.
  Future<void> _reload({bool syncRemote = true}) async {
    _userBooks = _repository.allUserBooks();
    _books = _repository.allBooks();
    await _normalizeLoadedUserBooks();
    _readingSessions = _repository.readingSessions();
    if (!_disposed) notifyListeners();
    if (syncRemote) {
      await _syncRemoteBooksIfNeeded();
    }
  }

  Future<void> _enrichMissingPageCounts() async {
    const maxEnrichPerLoad = 10;
    var enrichedCount = 0;
    for (var i = 0; i < _books.length && enrichedCount < maxEnrichPerLoad; i++) {
      final book = _books[i];
      final lookupKey = _bookLookupKey(book);
      if (book.knownPageCount == 0 && _pageCountLookupAttempted.add(lookupKey)) {
        try {
          final enriched = await _bookRepository.ensurePageCount(book);
          final improved = enriched.knownPageCount > book.knownPageCount ||
              (book.pageCount == 1 && enriched.pageCount == 0);
          if (improved) {
            _books[i] = enriched;
            enrichedCount++;
            try {
              await LocalStore.instance.putBook(enriched);
            } catch (e) {
              debugPrint('Failed to persist enriched book ${book.id}: $e');
            }
          }
        } catch (e) {
          debugPrint('Page-count enrichment failed for ${book.id}: $e');
        }
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _authProvider.removeListener(_handleAuthChanged);
    super.dispose();
  }

  Book? bookById(String id) =>
      _books.where((book) => book.id == id).firstOrNull;
  UserBook? userBookById(String id) =>
      _userBooks.where((book) => book.bookId == id).firstOrNull;

  /// Finds the best stored copy of [book] even when a home/search feed supplied
  /// the same book with a different upstream id. ISBN is preferred, then a
  /// normalized title+author match is used as a conservative fallback.
  Book? bookFor(Book book) {
    final candidates = _matchingBooksFor(book);
    if (candidates.isEmpty) return null;
    candidates.sort(
      (left, right) => _storedBookScore(book, right)
          .compareTo(_storedBookScore(book, left)),
    );
    return candidates.first;
  }

  /// Finds progress for [book] from every matching stored copy, not just the
  /// incoming id. This prevents stale duplicate records from showing the fake
  /// legacy page `1` when another copy has the real current page/metadata.
  UserBook? userBookFor(Book book) {
    final candidates = _matchingBooksFor(book);
    final candidateIds = <String>{book.id, ...candidates.map((item) => item.id)};
    final matches = _userBooks
        .where((userBook) => candidateIds.contains(userBook.bookId))
        .map(
          (userBook) => _normalizeUserBookProgress(
            userBook,
            bookById(userBook.bookId),
            incomingBook: book,
          ),
        )
        .toList();
    if (matches.isEmpty) return null;
    matches.sort(_compareUserBooks);
    return matches.first;
  }

  List<UserBook> byShelf(ReadingShelf shelf) =>
      _userBooks.where((book) => book.shelf == shelf).toList();

  List<UserBook> get favorites =>
      _userBooks.where((book) => book.isFavorite).toList();

  List<(Book, UserBook)> pairedByShelf(ReadingShelf shelf) {
    return byShelf(shelf)
        .map((userBook) {
          final book = bookById(userBook.bookId);
          return book == null ? null : (book, userBook);
        })
        .whereType<(Book, UserBook)>()
        .toList();
  }

  List<(Book, UserBook)> get favoritePairs {
    return favorites
        .map((userBook) {
          final book = bookById(userBook.bookId);
          return book == null ? null : (book, userBook);
        })
        .whereType<(Book, UserBook)>()
        .toList();
  }

  List<(Book, UserBook)> get currentlyReadingPairs =>
      pairedByShelf(ReadingShelf.currentlyReading);

  Future<void> addToShelf(Book book, ReadingShelf shelf) async {
    debugPrint('addToShelf called for book: ${book.id}, shelf: $shelf');
    final (baseBook, existing) = _saveTarget(book);
    final now = DateTime.now();
    final knownTotal = _knownTotal(baseBook, existing);
    final savedBook = _bookWithKnownTotal(baseBook, knownTotal);
    final userBook = existing == null
        ? UserBook.fromBook(savedBook, shelf)
        : existing.copyWith(
            shelf: shelf,
            totalPages: knownTotal,
            startedAt: shelf == ReadingShelf.currentlyReading
                ? existing.startedAt ?? now
                : null,
            finishedAt: shelf == ReadingShelf.finished ? now : null,
            currentPage: shelf == ReadingShelf.finished && knownTotal > 0
                ? knownTotal
                : _normalizedCurrentPage(existing.currentPage, knownTotal),
            lastReadAt: shelf == ReadingShelf.currentlyReading ||
                    shelf == ReadingShelf.finished
                ? now
                : null,
            clearStartedAt: shelf == ReadingShelf.wantToRead,
            clearFinishedAt: shelf != ReadingShelf.finished,
            clearLastReadAt: shelf == ReadingShelf.wantToRead,
          );
    debugPrint('Saving to local storage...');
    await _repository.save(savedBook, userBook);
    debugPrint('Reloading after save...');
    await _reload(syncRemote: false);
    debugPrint('Syncing to Firebase...');
    await _sync(savedBook, userBook);
    debugPrint('addToShelf completed');
  }

  Future<void> toggleFavorite(Book book) async {
    final (baseBook, existing) = _saveTarget(book);
    final knownTotal = _knownTotal(baseBook, existing);
    final savedBook = _bookWithKnownTotal(baseBook, knownTotal);
    final userBook = existing == null
        ? UserBook.fromBook(savedBook, ReadingShelf.wantToRead).copyWith(
            isFavorite: true,
          )
        : existing.copyWith(isFavorite: !existing.isFavorite);
    await _repository.save(savedBook, userBook);
    await _reload(syncRemote: false);
    await _sync(savedBook, userBook);
  }

  Future<void> updateProgress(
    Book book,
    int currentPage, {
    int? totalPages,
  }) async {
    final (baseBook, stored) = _saveTarget(book);
    var syncedTotal = _knownTotal(baseBook, stored, totalPages: totalPages);
    if (syncedTotal > 0 && currentPage > syncedTotal) {
      syncedTotal = currentPage;
    }
    final savedBook = _bookWithKnownTotal(baseBook, syncedTotal);
    final existing =
        stored ?? UserBook.fromBook(savedBook, ReadingShelf.currentlyReading);
    final page = _normalizedCurrentPage(currentPage, syncedTotal);
    final now = DateTime.now();
    final pagesRead = page - existing.currentPage;
    final isFinished = syncedTotal > 0 && page >= syncedTotal;
    final userBook = existing.copyWith(
      currentPage: page,
      shelf: isFinished ? ReadingShelf.finished : ReadingShelf.currentlyReading,
      startedAt: existing.startedAt ?? now,
      finishedAt: isFinished ? now : null,
      totalPages: syncedTotal,
      lastReadAt: page > 0 ? now : existing.lastReadAt,
      clearFinishedAt: !isFinished,
    );
    await _repository.save(savedBook, userBook);
    if (pagesRead > 0) {
      await _repository.addReadingSession(
        bookId: savedBook.id,
        pagesRead: pagesRead,
        readAt: now,
      );
    }
    await _reload(syncRemote: false);
    await _sync(savedBook, userBook);
  }

  Future<void> saveReview(
    Book book, {
    required double rating,
    required String notes,
  }) async {
    final (baseBook, stored) = _saveTarget(book);
    final existing =
        stored ?? UserBook.fromBook(baseBook, ReadingShelf.wantToRead);
    final knownTotal = _knownTotal(baseBook, existing);
    final savedBook = _bookWithKnownTotal(baseBook, knownTotal);
    final userBook = existing.copyWith(
      rating: rating,
      notes: notes,
      totalPages: knownTotal,
    );
    await _repository.save(savedBook, userBook);
    await _reload(syncRemote: false);
    await _sync(savedBook, userBook);
  }

  Future<void> markDownloaded(Book book, String path, String fileType) async {
    final (baseBook, stored) = _saveTarget(book);
    final existing =
        stored ?? UserBook.fromBook(baseBook, ReadingShelf.downloaded);
    final knownTotal = _knownTotal(baseBook, existing);
    final savedBook = _bookWithKnownTotal(baseBook, knownTotal);
    final userBook = existing.copyWith(
      shelf: ReadingShelf.downloaded,
      localFilePath: path,
      localFileType: fileType,
      totalPages: knownTotal,
    );
    await _repository.save(savedBook, userBook);
    await _reload(syncRemote: false);
    await _sync(savedBook, userBook);
  }

  Future<void> remove(String bookId) async {
    await _repository.remove(bookId);
    await _reload(syncRemote: false);
    if (FirebaseBootstrap.isReady &&
        FirebaseAuth.instance.currentUser != null &&
        !LocalStore.instance.isGuestMode) {
      await _syncService.removeUserBook(
        uid: FirebaseAuth.instance.currentUser!.uid,
        bookId: bookId,
      );
    }
  }

  Future<void> reorderInShelf(
    int oldIndex,
    int newIndex,
    List<(Book, UserBook)> currentPairs,
  ) async {
    if (oldIndex < 0 ||
        oldIndex >= currentPairs.length ||
        newIndex < 0 ||
        newIndex >= currentPairs.length) {
      return;
    }
    final now = DateTime.now();
    final adjustedNewIndex = oldIndex < newIndex ? newIndex + 1 : newIndex;

    final reordered = [...currentPairs];
    reordered.insert(adjustedNewIndex, reordered.removeAt(oldIndex));

    for (var i = 0; i < reordered.length; i++) {
      final item = reordered[i];
      final updated = UserBook(
        bookId: item.$2.bookId,
        shelf: item.$2.shelf,
        currentPage: item.$2.currentPage,
        totalPages: item.$2.totalPages,
        rating: item.$2.rating,
        notes: item.$2.notes,
        startedAt: item.$2.startedAt,
        finishedAt: item.$2.finishedAt,
        updatedAt: now.subtract(Duration(milliseconds: i)),
        localFilePath: item.$2.localFilePath,
        localFileType: item.$2.localFileType,
        isFavorite: item.$2.isFavorite,
        addedAt: item.$2.addedAt,
        lastReadAt: item.$2.lastReadAt,
      );
      await _repository.saveUserBookOnly(updated);
    }
    await _reload(syncRemote: false);
  }

  Future<void> clearLocalFile(Book book) async {
    final (baseBook, stored) = _saveTarget(book);
    if (stored == null || !stored.hasLocalFile) return;

    final knownTotal = _knownTotal(baseBook, stored);
    final savedBook = _bookWithKnownTotal(baseBook, knownTotal);
    final fallbackShelf = stored.currentPage > 0
        ? ReadingShelf.currentlyReading
        : ReadingShelf.wantToRead;
    final userBook = stored.copyWith(
      shelf: stored.shelf == ReadingShelf.downloaded
          ? fallbackShelf
          : stored.shelf,
      localFilePath: '',
      localFileType: '',
      totalPages: knownTotal,
    );
    await _repository.save(savedBook, userBook);
    await _reload(syncRemote: false);
    await _sync(savedBook, userBook);
  }

  Future<void> _normalizeLoadedUserBooks() async {
    for (var i = 0; i < _userBooks.length; i++) {
      final userBook = _userBooks[i];
      final normalized = _normalizeUserBookProgress(
        userBook,
        bookById(userBook.bookId),
      );
      if (normalized.currentPage != userBook.currentPage ||
          normalized.totalPages != userBook.totalPages) {
        _userBooks[i] = normalized;
        try {
          await LocalStore.instance.putUserBook(normalized);
        } catch (e) {
          debugPrint('Failed to persist normalized progress ${userBook.bookId}: $e');
        }
      }
    }
  }

  Future<void> _sync(Book book, UserBook userBook) async {
    if (!FirebaseBootstrap.isReady) {
      debugPrint('Firebase not ready');
      return;
    }
    if (LocalStore.instance.isGuestMode) {
      debugPrint('Guest mode enabled');
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      debugPrint('No user logged in');
      return;
    }
    debugPrint('Syncing book ${book.id} for user ${user.uid}');
    try {
      await _syncService.upsertUserBook(
        uid: user.uid,
        book: book,
        userBook: userBook,
      );
      debugPrint('Successfully synced book ${book.id}');
    } catch (e) {
      debugPrint('Error syncing book: $e');
    }
  }

  void _handleAuthChanged() {
    Future.microtask(() async {
      if (_disposed) return;
      await load();
    });
  }

  Future<void> _syncRemoteBooksIfNeeded() async {
    if (_remoteSyncInProgress) return;
    if (!FirebaseBootstrap.isReady) return;
    if (LocalStore.instance.isGuestMode) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    _remoteSyncInProgress = true;
    try {
      final remoteItems = await _syncService.fetchUserBooks(uid: user.uid);
      if (remoteItems.isEmpty) {
        debugPrint('No remote shelf records found for ${user.uid}');
        return;
      }
      final mergedItems = remoteItems
          .map((item) => (item.$1, _preserveLocalDownload(item.$2)))
          .toList();
      await _repository.replaceRemoteData(mergedItems);
      _userBooks = _repository.allUserBooks();
      _books = _repository.allBooks();
      await _normalizeLoadedUserBooks();
      _readingSessions = _repository.readingSessions();
      notifyListeners();
    } catch (e) {
      debugPrint('Error restoring remote shelf data: $e');
    } finally {
      _remoteSyncInProgress = false;
    }
  }

  (Book, UserBook?) _saveTarget(Book incoming) {
    final existing = userBookFor(incoming);
    final storedBook = existing == null
        ? bookFor(incoming)
        : bookById(existing.bookId) ?? bookFor(incoming);
    final baseBook = storedBook == null
        ? incoming
        : _mergeBookForSave(storedBook, incoming);
    return (baseBook, existing);
  }

  int _knownTotal(Book book, UserBook? existing, {int? totalPages}) {
    var total = book.knownPageCount;
    if (existing != null && existing.totalPages > 1 && existing.totalPages > total) {
      total = existing.totalPages;
    }
    if (totalPages != null && totalPages > 1 && totalPages > total) {
      total = totalPages;
    }
    return total;
  }

  Book _bookWithKnownTotal(Book book, int knownTotal) {
    if (knownTotal <= 0) {
      return book.pageCount <= 1 ? book.copyWith(pageCount: 0) : book;
    }
    return book.pageCount == knownTotal ? book : book.copyWith(pageCount: knownTotal);
  }

  int _normalizedCurrentPage(int currentPage, int knownTotal) {
    final safePage = currentPage < 0 ? 0 : currentPage;
    return knownTotal > 0 ? safePage.clamp(0, knownTotal).toInt() : safePage;
  }

  UserBook _normalizeUserBookProgress(
    UserBook userBook,
    Book? storedBook, {
    Book? incomingBook,
  }) {
    var total = userBook.totalPages > 1 ? userBook.totalPages : 0;
    final storedTotal = storedBook?.knownPageCount ?? 0;
    final incomingTotal = incomingBook?.knownPageCount ?? 0;
    if (storedTotal > total) total = storedTotal;
    if (incomingTotal > total) total = incomingTotal;

    var currentPage = userBook.currentPage < 0 ? 0 : userBook.currentPage;
  final looksLikeLegacyDefault = userBook.totalPages <= 1 &&
    currentPage <= 1 &&
    userBook.startedAt == null &&
    userBook.finishedAt == null &&
    userBook.lastReadAt == null;
    if (looksLikeLegacyDefault) currentPage = 0;
    if (total > 0 && currentPage > total) currentPage = total;

    if (currentPage == userBook.currentPage && total == userBook.totalPages) {
      return userBook;
    }
    return UserBook(
      bookId: userBook.bookId,
      shelf: userBook.shelf,
      currentPage: currentPage,
      totalPages: total,
      rating: userBook.rating,
      notes: userBook.notes,
      startedAt: userBook.startedAt,
      finishedAt: userBook.finishedAt,
      updatedAt: userBook.updatedAt,
      localFilePath: userBook.localFilePath,
      localFileType: userBook.localFileType,
      isFavorite: userBook.isFavorite,
      addedAt: userBook.addedAt,
      lastReadAt: userBook.lastReadAt,
    );
  }

  UserBook _preserveLocalDownload(UserBook remote) {
    final local = userBookById(remote.bookId);
    if (local == null || !local.hasLocalFile) return remote;
    return UserBook(
      bookId: remote.bookId,
      shelf: local.shelf == ReadingShelf.downloaded
          ? ReadingShelf.downloaded
          : remote.shelf,
      currentPage: remote.currentPage,
      totalPages: remote.totalPages,
      rating: remote.rating,
      notes: remote.notes,
      startedAt: remote.startedAt,
      finishedAt: remote.finishedAt,
      updatedAt: remote.updatedAt,
      localFilePath: local.localFilePath,
      localFileType: local.localFileType,
      isFavorite: remote.isFavorite,
      addedAt: remote.addedAt,
      lastReadAt: remote.lastReadAt,
    );
  }

  int _compareUserBooks(UserBook left, UserBook right) {
    final quality = _userBookQuality(right).compareTo(_userBookQuality(left));
    if (quality != 0) return quality;
    final rightReadAt = right.lastReadAt ?? right.updatedAt;
    final leftReadAt = left.lastReadAt ?? left.updatedAt;
    return rightReadAt.compareTo(leftReadAt);
  }

  int _userBookQuality(UserBook userBook) {
    var score = 0;
    if (userBook.currentPage > 1) {
      score += 600;
    } else if (userBook.currentPage == 1 && userBook.totalPages > 1) {
      score += 350;
    }
    if (userBook.totalPages > 1) score += 180;
    if (userBook.shelf == ReadingShelf.currentlyReading) score += 90;
    if (userBook.shelf == ReadingShelf.finished) score += 80;
    if (userBook.hasLocalFile) score += 25;
    if (userBook.isFavorite) score += 10;
    return score;
  }

  Book _mergeBookForSave(Book stored, Book incoming) {
    return stored.copyWith(
      title: _betterText(stored.title, incoming.title, genericValues: const [
        '',
        'Untitled',
        'Book not found',
      ]),
      authors: stored.authors.isNotEmpty ? stored.authors : incoming.authors,
      description: _betterText(stored.description, incoming.description),
      thumbnail: _betterText(stored.thumbnail, incoming.thumbnail),
      pageCount: _betterPageCount(stored, incoming),
      publishedDate: _betterText(stored.publishedDate, incoming.publishedDate),
      categories: _mergeLists(stored.categories, incoming.categories),
      language: _betterText(stored.language, incoming.language),
      publisher: _betterText(stored.publisher, incoming.publisher),
      isbn10: _betterText(stored.isbn10, incoming.isbn10),
      isbn13: _betterText(stored.isbn13, incoming.isbn13),
      previewLink: _betterText(stored.previewLink, incoming.previewLink),
      infoLink: _betterText(stored.infoLink, incoming.infoLink),
      webReaderLink: _betterText(stored.webReaderLink, incoming.webReaderLink),
      epubDownloadLink: _betterText(stored.epubDownloadLink, incoming.epubDownloadLink),
      pdfDownloadLink: _betterText(stored.pdfDownloadLink, incoming.pdfDownloadLink),
      source: _betterText(stored.source, incoming.source),
    );
  }

  int _betterPageCount(Book stored, Book incoming) {
    if (incoming.knownPageCount > stored.knownPageCount) return incoming.pageCount;
    if (stored.knownPageCount > 0) return stored.pageCount;
    return 0;
  }

  String _betterText(
    String current,
    String incoming, {
    List<String> genericValues = const [''],
  }) {
    final normalizedCurrent = current.trim();
    final normalizedIncoming = incoming.trim();
    final currentIsGeneric = genericValues
        .map((value) => value.trim().toLowerCase())
        .contains(normalizedCurrent.toLowerCase());
    if ((normalizedCurrent.isEmpty || currentIsGeneric) && normalizedIncoming.isNotEmpty) {
      return normalizedIncoming;
    }
    return current;
  }

  List<String> _mergeLists(List<String> current, List<String> incoming) {
    final seen = <String>{};
    final merged = <String>[];
    for (final item in [...current, ...incoming]) {
      final clean = item.trim();
      if (clean.isEmpty) continue;
      if (seen.add(clean.toLowerCase())) merged.add(clean);
    }
    return merged;
  }

  List<Book> _matchingBooksFor(Book incoming) {
    final matches = <Book>[];
    final seen = <String>{};

    void add(Book? book) {
      if (book == null) return;
      if (seen.add(book.id)) matches.add(book);
    }

    add(bookById(incoming.id));

    final incomingIsbns = _isbnKeys(incoming);
    if (incomingIsbns.isNotEmpty) {
      for (final stored in _books) {
        if (_isbnKeys(stored).any(incomingIsbns.contains)) add(stored);
      }
    }

    final incomingIdentity = _titleAuthorIdentity(incoming);
    if (incomingIdentity.isNotEmpty) {
      for (final stored in _books) {
        if (_titleAuthorIdentity(stored) == incomingIdentity) add(stored);
      }
    }

    return matches;
  }

  int _storedBookScore(Book incoming, Book stored) {
    var score = 0;
    if (stored.id == incoming.id) score += 20;
    if (_isbnKeys(stored).any(_isbnKeys(incoming).contains)) score += 80;
    if (_titleAuthorIdentity(stored) == _titleAuthorIdentity(incoming)) {
      score += 50;
    }
    if (stored.knownPageCount > 0) score += 35;
    final userBook = userBookById(stored.id);
    if (userBook != null) {
      final normalized = _normalizeUserBookProgress(userBook, stored);
      score += 25 + _userBookQuality(normalized);
    }
    if (stored.description.isNotEmpty) score += 5;
    if (stored.thumbnail.isNotEmpty) score += 5;
    return score;
  }

  String _bookLookupKey(Book book) {
    final isbnKey = _isbnKeys(book).join('|');
    if (isbnKey.isNotEmpty) return 'isbn:$isbnKey';
    final identity = _titleAuthorIdentity(book);
    if (identity.isNotEmpty) return 'identity:$identity';
    return 'id:${book.id}';
  }

  Set<String> _isbnKeys(Book book) {
    return {book.isbn13, book.isbn10}
        .map((isbn) => isbn.replaceAll(RegExp(r'[^0-9Xx]'), '').toLowerCase())
        .where((isbn) => isbn.length == 10 || isbn.length == 13)
        .toSet();
  }

  String _titleAuthorIdentity(Book book) {
    final title = _normalizeIdentityText(book.title);
    if (title.isEmpty) return '';
    final author = book.authors.isEmpty
        ? ''
        : _normalizeIdentityText(book.authors.first);
    if (author.isEmpty) return title;
    return '$title|$author';
  }

  String _normalizeIdentityText(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9ğüşöçıİĞÜŞÖÇ]+', unicode: true), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
