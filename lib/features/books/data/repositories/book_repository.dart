import 'package:flutter/foundation.dart';

import '../models/book.dart';
import '../services/dbooks_service.dart';
import '../services/google_books_service.dart';
import '../services/gutendex_service.dart';
import '../services/nyt_books_service.dart';
import '../services/open_library_service.dart';

class BookRepository {
  BookRepository({
    required DBooksService dBooks,
    required GoogleBooksService googleBooks,
    required GutendexService gutendex,
    required OpenLibraryService openLibrary,
    required NytBooksService nytBooks,
  })  : _dBooks = dBooks,
        _googleBooks = googleBooks,
        _gutendex = gutendex,
        _openLibrary = openLibrary,
        _nytBooks = nytBooks;

  final DBooksService _dBooks;
  final GoogleBooksService _googleBooks;
  final GutendexService _gutendex;
  final OpenLibraryService _openLibrary;
  final NytBooksService _nytBooks;

  Future<List<Book>> search(
    String query, {
    String? languageCode,
    String? yearFilter,
    String? langFilter,
    String? categoryFilter,
  }) async {
    final results = <Book>[];
    Object? lastError;

    Future<List<Book>> safe(Future<List<Book>> Function() call) async {
      try {
        return await call();
      } catch (e) {
        lastError ??= e;
        debugPrint('Search failed: $e');
        return const [];
      }
    }

    final futures = [
      safe(() => _googleBooks.search(
            query: query,
            maxResults: 20,
            langRestrict: _googleBooksLanguageCode(languageCode),
          )),
      safe(() => _openLibrary.search(query, limit: 12)),
      safe(() => _dBooks.search(query, limit: 8)),
      safe(() => _gutendex.searchPublicDomain(query, limit: 8)),
    ];

    final allResults = await Future.wait(futures);
    for (final list in allResults) {
      results.addAll(list);
    }

    var externalBooks = _dedupe(results).take(30).toList();
    externalBooks = _applyFilters(
      externalBooks,
      yearFilter: yearFilter,
      langFilter: langFilter,
      categoryFilter: categoryFilter,
    );

    final enrichedBooks = await _enrichBooksWithGoogleMetadata(
      externalBooks,
      languageCode: languageCode,
    );
    final books = _dedupe(enrichedBooks).take(30).toList();
    final error = lastError;
    if (books.isEmpty && error != null) throw error;
    return books;
  }

  List<Book> _applyFilters(
    List<Book> books, {
    String? yearFilter,
    String? langFilter,
    String? categoryFilter,
  }) {
    if ((yearFilter == null || yearFilter.isEmpty) &&
        (langFilter == null || langFilter.isEmpty) &&
        (categoryFilter == null || categoryFilter.isEmpty)) {
      return books;
    }
    return books.where((book) {
      if (yearFilter != null && yearFilter.isNotEmpty) {
        final year = int.tryParse(yearFilter);
        final bookYear = int.tryParse(book.publishedDate.split('-').first);
        if (year != null && bookYear != null && bookYear != year) {
          return false;
        }
      }
      if (langFilter != null && langFilter.isNotEmpty) {
        if (book.language.toLowerCase() != langFilter.toLowerCase()) {
          return false;
        }
      }
      if (categoryFilter != null && categoryFilter.isNotEmpty) {
        final cats = book.categories.join(' ').toLowerCase();
        if (!cats.contains(categoryFilter.toLowerCase())) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  String? _googleBooksLanguageCode(String? languageCode) {
    final code = languageCode?.trim().toLowerCase();
    if (code == null || code.isEmpty) return null;
    return code.split(RegExp('[-_]')).first;
  }

  Future<Book?> byIsbn(String isbn) async {
    final cleanIsbn = isbn.trim();
    if (cleanIsbn.isEmpty) return null;

    try {
      final result = await _openLibrary.byIsbn(cleanIsbn);
      if (result != null) {
        return await _enrichBookWithGoogleMetadata(result);
      }
    } catch (e) {
      debugPrint('Open Library ISBN lookup failed: $e');
    }

    try {
      final result = await _dBooks.byIsbn(cleanIsbn);
      if (result != null) {
        return await _enrichBookWithGoogleMetadata(result);
      }
    } catch (e) {
      debugPrint('DBooks ISBN lookup failed: $e');
    }

    try {
      final googleMetadata = await _googleMetadataForIsbn(cleanIsbn);
      if (googleMetadata != null) return await _ensurePageCount(googleMetadata);
    } catch (e) {
      debugPrint('Google Books ISBN metadata lookup failed: $e');
    }

    return null;
  }

  Future<List<Book>> topBooks() async {
    try {
      if (_nytBooks.isConfigured) {
        final nytResults = await _nytBooks.bestSellers();
        if (nytResults.isNotEmpty) {
          return _enrichBooksWithGoogleMetadata(nytResults.take(20).toList());
        }
      }
    } catch (e) {
      debugPrint('NYT bestsellers failed: $e');
    }

    try {
      final results = await Future.wait([
        _googleBooks.search(
          query: 'subject:bestseller',
          maxResults: 12,
          orderBy: 'newest',
        ),
        _openLibrary.search('subject:bestseller', limit: 12),
        _dBooks.search('bestseller', limit: 8),
      ]);
      final merged = <Book>[];
      for (final list in results) {
        merged.addAll(list);
      }
      return _enrichBooksWithGoogleMetadata(_dedupe(merged).take(20).toList());
    } catch (e) {
      debugPrint('External bestseller search failed: $e');
      return const [];
    }
  }

  Future<List<Book>> upcomingBooks() async {
    try {
      final results = await Future.wait([
        _googleBooks.search(
          query: 'subject:fiction',
          maxResults: 12,
          showPreorders: true,
        ),
        _openLibrary.search('subject:fiction', limit: 12),
        _dBooks.search('fiction', limit: 8),
      ]);
      final merged = <Book>[];
      for (final list in results) {
        merged.addAll(list);
      }
      return _enrichBooksWithGoogleMetadata(_dedupe(merged).take(20).toList());
    } catch (e) {
      debugPrint('External upcoming search failed: $e');
      return const [];
    }
  }

  Future<List<Book>> publicDomainPicks() async {
    try {
      final results = await _gutendex.searchPublicDomain('literature', limit: 20);
      return _enrichBooksWithGoogleMetadata(_dedupe(results));
    } catch (e) {
      debugPrint('Gutendex search failed: $e');
      try {
        return _enrichBooksWithGoogleMetadata(
          _dedupe(await _openLibrary.search('subject:classics', limit: 20)),
        );
      } catch (e2) {
        debugPrint('Open Library classics search failed: $e2');
        return const [];
      }
    }
  }

  Future<List<Book>> recommendations({
    required List<String> favoriteAuthors,
    required List<String> favoriteCategories,
  }) async {
    final query = favoriteAuthors.isNotEmpty
        ? favoriteAuthors.first
        : favoriteCategories.isNotEmpty
            ? favoriteCategories.first
            : 'fiction';

    try {
      final results = await Future.wait([
        _googleBooks.search(query: query, maxResults: 15),
        _openLibrary.search(query, limit: 10),
        _dBooks.search(query, limit: 8),
      ]);
      final merged = <Book>[];
      for (final list in results) {
        merged.addAll(list);
      }
      return _enrichBooksWithGoogleMetadata(_dedupe(merged).take(20).toList());
    } catch (e) {
      debugPrint('Recommendation search failed: $e');
      return const [];
    }
  }

  Future<List<Book>> _enrichBooksWithGoogleMetadata(
    List<Book> books, {
    String? languageCode,
  }) async {
    if (books.isEmpty) return books;
    final enriched = await Future.wait(
      books.map(
        (book) => _enrichBookWithGoogleMetadata(
          book,
          languageCode: languageCode,
        ),
      ),
    );
    return enriched.whereType<Book>().toList();
  }

  Future<Book?> _enrichBookWithGoogleMetadata(
    Book book, {
    String? languageCode,
  }) async {
    try {
      final metadata = await _googleMetadataForBook(
        book,
        languageCode: languageCode,
      );
      if (metadata == null) return await _ensurePageCount(book);
      final merged = _mergeBookMetadata(book, metadata);
      return await _ensurePageCount(merged);
    } catch (e) {
      debugPrint('Google metadata enrichment failed for ${book.id}: $e');
      return await _ensurePageCount(book);
    }
  }

  Future<Book> _ensurePageCount(Book book) async {
    final base = book.pageCount == 1 ? book.copyWith(pageCount: 0) : book;
    try {
      if (base.knownPageCount > 0) return base;

      final isbn = base.isbn13.trim().isNotEmpty
          ? base.isbn13.trim()
          : base.isbn10.trim();
      if (isbn.isNotEmpty) {
        try {
          final ol = await _openLibrary.byIsbn(isbn);
          if (ol != null && ol.knownPageCount > 0) {
            return base.copyWith(pageCount: ol.pageCount);
          }
        } catch (e) {
          debugPrint('OpenLibrary ISBN pageCount lookup failed: $e');
        }

        try {
          final db = await _dBooks.byIsbn(isbn);
          if (db != null && db.knownPageCount > 0) {
            return base.copyWith(pageCount: db.pageCount);
          }
        } catch (e) {
          debugPrint('DBooks ISBN pageCount lookup failed: $e');
        }

        try {
          final gut = await _gutendex.searchPublicDomain(isbn, limit: 3);
          for (final item in gut) {
            if (item.knownPageCount > 0 && _isLikelySameBook(base, item)) {
              return base.copyWith(pageCount: item.pageCount);
            }
          }
        } catch (e) {
          debugPrint('Gutendex ISBN lookup failed: $e');
        }

        try {
          final g = await _googleMetadataForIsbn(isbn);
          if (g != null && g.knownPageCount > 0) {
            return base.copyWith(pageCount: g.pageCount);
          }
        } catch (e) {
          debugPrint('Google ISBN pageCount lookup failed: $e');
        }
      }

      final titleQuery = '${base.title} ${base.authors.isNotEmpty ? base.authors.first : ''}'.trim();
      if (titleQuery.isNotEmpty) {
        try {
          final ols = await _openLibrary.search(base.title, limit: 5);
          for (final item in ols) {
            if (item.knownPageCount > 0 && _isLikelySameBook(base, item)) {
              return base.copyWith(pageCount: item.pageCount);
            }
          }
        } catch (e) {
          debugPrint('OpenLibrary title lookup failed: $e');
        }

        try {
          final dbs = await _dBooks.search(titleQuery, limit: 5, includeDetails: true);
          for (final item in dbs) {
            if (item.knownPageCount > 0 && _isLikelySameBook(base, item)) {
              return base.copyWith(pageCount: item.pageCount);
            }
          }
        } catch (e) {
          debugPrint('DBooks title lookup failed: $e');
        }

        try {
          final guts = await _gutendex.searchPublicDomain(base.title, limit: 5);
          for (final item in guts) {
            if (item.knownPageCount > 0 && _isLikelySameBook(base, item)) {
              return base.copyWith(pageCount: item.pageCount);
            }
          }
        } catch (e) {
          debugPrint('Gutendex title lookup failed: $e');
        }

        try {
          final gresults = await _googleBooks.search(
            query: _googleMetadataQueryForBook(base),
            maxResults: 5,
            fullProjection: true,
          );
          for (final item in gresults) {
            if (item.knownPageCount > 0 && _isLikelySameBook(base, item)) {
              return base.copyWith(pageCount: item.pageCount);
            }
          }
        } catch (e) {
          debugPrint('Google title lookup failed: $e');
        }
      }
    } catch (e) {
      debugPrint('Ensure page count failed for ${book.id}: $e');
    }
    return base;
  }

  Future<Book> ensurePageCount(Book book) => _ensurePageCount(book);

  Future<Book> ensureMetadata(Book book, {String? languageCode}) async {
    final enriched = await _enrichBookWithGoogleMetadata(
      book,
      languageCode: languageCode,
    );
    return enriched ?? await _ensurePageCount(book);
  }

  Future<Book?> _googleMetadataForIsbn(String isbn) async {
    try {
      final result = await _googleBooks.byIsbn(isbn);
      return result;
    } catch (e) {
      debugPrint('Google Books ISBN metadata lookup failed: $e');
      return null;
    }
  }

  Future<Book?> _googleMetadataForBook(
    Book book, {
    String? languageCode,
  }) async {
    final isbn = book.isbn13.trim().isNotEmpty
        ? book.isbn13.trim()
        : book.isbn10.trim();
    if (isbn.isNotEmpty) {
      final byIsbn = await _googleMetadataForIsbn(isbn);
      if (byIsbn != null) return byIsbn;
    }

    final query = _googleMetadataQueryForBook(book);
    if (query.isEmpty) return null;

    final results = await _googleBooks.search(
      query: query,
      maxResults: 5,
      langRestrict: _googleBooksLanguageCode(languageCode ?? book.language),
      fullProjection: true,
    );
    if (results.isEmpty) return null;
    return _bestMetadataMatch(book, results);
  }

  String _googleMetadataQueryForBook(Book book) {
    final parts = <String>[];
    final title = _sanitizeQueryPart(book.title);
    final author = _sanitizeQueryPart(
      book.authors.isNotEmpty ? book.authors.first : book.authorLine,
    );
    if (title.isNotEmpty) parts.add('intitle:"$title"');
    if (author.isNotEmpty && author != 'Unknown author') {
      parts.add('inauthor:"$author"');
    }
    return parts.join(' ').trim();
  }

  String _sanitizeQueryPart(String value) {
    return value.replaceAll('"', '').trim();
  }

  Book _mergeBookMetadata(Book base, Book metadata) {
    return base.copyWith(
      title: _preferredTitle(base.title, metadata.title),
      authors: metadata.authors.isNotEmpty ? metadata.authors : base.authors,
      description: _preferNonEmpty(metadata.description, base.description),
      thumbnail: _preferNonEmpty(metadata.thumbnail, base.thumbnail),
      pageCount: _bestPageCount(base, metadata),
      publishedDate: _preferNonEmpty(metadata.publishedDate, base.publishedDate),
      categories: _mergeLists(base.categories, metadata.categories),
      language: _preferNonEmpty(metadata.language, base.language),
      publisher: _preferNonEmpty(metadata.publisher, base.publisher),
      isbn10: base.isbn10.isNotEmpty ? base.isbn10 : metadata.isbn10,
      isbn13: base.isbn13.isNotEmpty ? base.isbn13 : metadata.isbn13,
      previewLink: _preferNonEmpty(metadata.previewLink, base.previewLink),
      infoLink: _preferNonEmpty(metadata.infoLink, base.infoLink),
      webReaderLink: _preferNonEmpty(metadata.webReaderLink, base.webReaderLink),
      epubDownloadLink: _preferNonEmpty(base.epubDownloadLink, metadata.epubDownloadLink),
      pdfDownloadLink: _preferNonEmpty(base.pdfDownloadLink, metadata.pdfDownloadLink),
      source: base.source,
    );
  }

  int _bestPageCount(Book base, Book metadata) {
    if (metadata.knownPageCount > 0) return metadata.pageCount;
    if (base.knownPageCount > 0) return base.pageCount;
    return 0;
  }

  String _preferredTitle(String baseTitle, String metadataTitle) {
    final base = baseTitle.trim();
    final metadata = metadataTitle.trim();
    if (metadata.isEmpty) return baseTitle;
    if (base.isEmpty || base.toLowerCase() == 'untitled') return metadata;
    if (_normalizeIdentityText(base) == _normalizeIdentityText(metadata)) {
      return metadata;
    }
    return baseTitle;
  }

  String _preferNonEmpty(String current, String incoming) {
    return incoming.trim().isNotEmpty ? incoming : current;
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

  Book? _bestMetadataMatch(Book base, List<Book> candidates) {
    Book? best;
    var bestScore = -1;
    for (final candidate in candidates) {
      final score = _metadataMatchScore(base, candidate);
      if (score > bestScore) {
        bestScore = score;
        best = candidate;
      }
    }
    return bestScore >= 55 ? best : null;
  }

  bool _isLikelySameBook(Book base, Book candidate) {
    return _metadataMatchScore(base, candidate) >= 55;
  }

  int _metadataMatchScore(Book base, Book candidate) {
    if (_sharesIsbn(base, candidate)) return 100;

    final baseTitle = _normalizeIdentityText(base.title);
    final candidateTitle = _normalizeIdentityText(candidate.title);
    if (baseTitle.isEmpty || candidateTitle.isEmpty) return 0;

    var score = 0;
    if (baseTitle == candidateTitle) {
      score += 60;
    } else if (baseTitle.length > 5 &&
        candidateTitle.length > 5 &&
        (baseTitle.contains(candidateTitle) || candidateTitle.contains(baseTitle))) {
      score += 50;
    } else {
      final overlap = _wordOverlap(_words(baseTitle), _words(candidateTitle));
      if (overlap >= 0.75) {
        score += 45;
      } else if (overlap >= 0.55) {
        score += 30;
      }
    }

    if (_authorsOverlap(base, candidate)) {
      score += 35;
    } else if (base.authors.isEmpty || candidate.authors.isEmpty) {
      score += 10;
    } else {
      score -= 30;
    }

    if (candidate.knownPageCount > 0) score += 5;
    if (candidate.thumbnail.isNotEmpty) score += 3;
    if (candidate.description.isNotEmpty) score += 2;
    return score;
  }

  bool _sharesIsbn(Book a, Book b) {
    final aKeys = _isbnKeys(a);
    if (aKeys.isEmpty) return false;
    return _isbnKeys(b).any(aKeys.contains);
  }

  Set<String> _isbnKeys(Book book) {
    return {book.isbn13, book.isbn10}
        .map((isbn) => isbn.replaceAll(RegExp(r'[^0-9Xx]'), '').toLowerCase())
        .where((isbn) => isbn.length == 10 || isbn.length == 13)
        .toSet();
  }

  bool _authorsOverlap(Book base, Book candidate) {
    final baseAuthors = base.authors.map(_normalizeIdentityText).where((v) => v.isNotEmpty);
    final candidateAuthors = candidate.authors.map(_normalizeIdentityText).where((v) => v.isNotEmpty);
    for (final left in baseAuthors) {
      for (final right in candidateAuthors) {
        if (left == right || left.contains(right) || right.contains(left)) {
          return true;
        }
        final leftParts = _words(left);
        final rightParts = _words(right);
        if (_wordOverlap(leftParts, rightParts) >= 0.67) return true;
      }
    }
    return false;
  }

  Set<String> _words(String value) {
    return value
        .split(' ')
        .map((word) => word.trim())
        .where((word) => word.length > 1)
        .toSet();
  }

  double _wordOverlap(Set<String> left, Set<String> right) {
    if (left.isEmpty || right.isEmpty) return 0;
    final shared = left.where(right.contains).length;
    final denominator = left.length < right.length ? left.length : right.length;
    return shared / denominator;
  }

  String _normalizeIdentityText(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9ğüşöçıİĞÜŞÖÇ]+', unicode: true), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  List<Book> _dedupe(List<Book> books) {
    final seen = <String>{};
    final out = <Book>[];
    for (final book in books) {
      final key = (book.isbn13.isNotEmpty
              ? book.isbn13
              : book.isbn10.isNotEmpty
                  ? book.isbn10
                  : '${book.title}_${book.authorLine}')
          .toLowerCase();
      if (seen.add(key)) out.add(book);
    }
    return out;
  }
}
