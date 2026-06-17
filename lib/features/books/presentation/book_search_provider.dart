import 'package:flutter/foundation.dart';

import '../../../core/storage/local_store.dart';
import '../data/models/book.dart';
import '../data/repositories/book_repository.dart';

class BookSearchProvider extends ChangeNotifier {
  BookSearchProvider(this._repository);

  static const _recentQueriesKey = 'recentSearchQueries';
  static const _homeFeedsCacheKey = 'homeFeedsCacheV1';
  static const _homeFeedsCacheSavedAtKey = 'homeFeedsCacheSavedAtV1';
  static const _recommendationsCachePrefix = 'homeRecommendationsCacheV1';
  static const _homeCacheMaxAge = Duration(hours: 12);

  final BookRepository _repository;

  bool _searchLoading = false;
  bool _homeLoading = false;
  bool _recommendationsLoading = false;
  String? _error;
  String? _homeError;
  String? _yearFilter;
  String? _langFilter;
  String? _categoryFilter;
  List<Book> _results = [];
  List<Book> _topBooks = [];
  List<Book> _upcomingBooks = [];
  List<Book> _publicDomainBooks = [];
  List<Book> _recommendations = [];
  List<String> _recentQueries = [];
  String _recommendationCacheKey = '';
  int _totalItems = 0;

  /// Backward compatible loading flag.
  ///
  /// Existing widgets that still read `loading` will continue to work, but new
  /// code should prefer [searchLoading], [homeLoading] or
  /// [recommendationsLoading] so unrelated screens do not block each other.
  bool get loading => _searchLoading || _homeLoading || _recommendationsLoading;
  bool get searchLoading => _searchLoading;
  bool get homeLoading => _homeLoading;
  bool get recommendationsLoading => _recommendationsLoading;
  String? get error => _error;
  String? get homeError => _homeError;
  String? get yearFilter => _yearFilter;
  String? get langFilter => _langFilter;
  String? get categoryFilter => _categoryFilter;
  List<Book> get results => List.unmodifiable(_results);
  List<Book> get topBooks => List.unmodifiable(_topBooks);
  List<Book> get upcomingBooks => List.unmodifiable(_upcomingBooks);
  List<Book> get publicDomainBooks => List.unmodifiable(_publicDomainBooks);
  List<Book> get recommendations => List.unmodifiable(_recommendations);
  List<String> get recentQueries => List.unmodifiable(_recentQueries);
  int get totalItems => _totalItems;

  Future<void> loadSearchHistory() async {
    final raw = LocalStore.instance.getSetting<Object>(_recentQueriesKey);
    if (raw is List) {
      _recentQueries = raw
          .map((item) => '$item'.trim())
          .where((item) => item.isNotEmpty)
          .take(8)
          .toList();
      notifyListeners();
    }
  }

  Future<void> clearSearchHistory() async {
    _recentQueries = [];
    await LocalStore.instance.putSetting(_recentQueriesKey, _recentQueries);
    notifyListeners();
  }

  Future<void> search(String query, {String? languageCode}) async {
    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) return;
    if (_searchLoading) return;

    final normalized = trimmedQuery.replaceAll(RegExp(r'[-\s]'), '');
    final looksLikeIsbn = RegExp(r'^\d{10}(\d{3})?$').hasMatch(normalized);
    if (trimmedQuery.length < 3 && !looksLikeIsbn) {
      _error = 'Arama için en az 3 karakter yazın.';
      _results = [];
      _totalItems = 0;
      notifyListeners();
      return;
    }

    await _runSearch(() async {
      _results = await _repository.search(
        trimmedQuery,
        languageCode: languageCode,
        yearFilter: _yearFilter,
        langFilter: _langFilter,
        categoryFilter: _categoryFilter,
      );
      _totalItems = _results.length;
      await _rememberQuery(trimmedQuery);
    });
  }

  void setFilters({String? year, String? lang, String? category}) {
    _yearFilter = year;
    _langFilter = lang;
    _categoryFilter = category;
    notifyListeners();
  }

  void clearFilters() {
    _yearFilter = null;
    _langFilter = null;
    _categoryFilter = null;
    notifyListeners();
  }

  Future<Book?> byIsbn(String isbn) => _repository.byIsbn(isbn);

  Future<void> loadHomeFeeds({bool forceRefresh = false}) async {
    if (_homeLoading) return;

    final hasMemoryFeeds = _topBooks.isNotEmpty &&
        _upcomingBooks.isNotEmpty &&
        _publicDomainBooks.isNotEmpty;
    if (!forceRefresh &&
        hasMemoryFeeds &&
        _cacheIsFresh(_homeFeedsCacheSavedAtKey)) {
      return;
    }

    final restoredFromCache = _restoreCachedHomeFeeds();
    if (!forceRefresh &&
        restoredFromCache &&
        _cacheIsFresh(_homeFeedsCacheSavedAtKey)) {
      return;
    }

    await _runHome(() async {
      final feeds = await Future.wait([
        _repository.topBooks(),
        _repository.upcomingBooks(),
        _repository.publicDomainPicks(),
      ]);
      _topBooks = feeds[0];
      _upcomingBooks = feeds[1];
      _publicDomainBooks = feeds[2];
      await _saveHomeFeedsCache();
    });
  }

  Future<void> loadPersonalRecommendations({
    required List<String> authors,
    required List<String> categories,
    bool forceRefresh = false,
  }) async {
    final cacheKey = _cacheKey(authors, categories);
    if (_recommendationsLoading) return;
    if (cacheKey.isEmpty) return;

    if (!forceRefresh &&
        cacheKey == _recommendationCacheKey &&
        _recommendations.isNotEmpty &&
        _cacheIsFresh(_recommendationsSavedAtKey(cacheKey))) {
      return;
    }

    final restoredFromCache = _restoreCachedRecommendations(cacheKey);
    if (!forceRefresh &&
        restoredFromCache &&
        _cacheIsFresh(_recommendationsSavedAtKey(cacheKey))) {
      return;
    }

    _recommendationsLoading = true;
    _homeError = null;
    notifyListeners();
    try {
      _recommendations = await _repository.recommendations(
        favoriteAuthors: authors,
        favoriteCategories: categories,
      );
      _recommendationCacheKey = cacheKey;
      await _saveRecommendationsCache(cacheKey);
    } catch (error) {
      _homeError = '$error';
    } finally {
      _recommendationsLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadRecommendations({
    required List<String> authors,
    required List<String> categories,
  }) async {
    await _runSearch(() async {
      _results = await _repository.recommendations(
        favoriteAuthors: authors,
        favoriteCategories: categories,
      );
      _totalItems = _results.length;
    });
  }

  Future<void> _rememberQuery(String query) async {
    final normalized = query.trim();
    _recentQueries = [
      normalized,
      ..._recentQueries.where(
        (item) => item.toLowerCase() != normalized.toLowerCase(),
      ),
    ].take(8).toList();
    await LocalStore.instance.putSetting(_recentQueriesKey, _recentQueries);
  }

  String _cacheKey(List<String> authors, List<String> categories) {
    return [
      ...authors.map((item) => item.trim().toLowerCase()),
      ...categories.map((item) => item.trim().toLowerCase()),
    ].where((item) => item.isNotEmpty).join('|');
  }

  bool _restoreCachedHomeFeeds() {
    final raw = LocalStore.instance.getSetting<Object>(_homeFeedsCacheKey);
    if (raw is! Map) return false;
    final top = _booksFromRaw(raw['topBooks']);
    final upcoming = _booksFromRaw(raw['upcomingBooks']);
    final publicDomain = _booksFromRaw(raw['publicDomainBooks']);
    if (top.isEmpty && upcoming.isEmpty && publicDomain.isEmpty) return false;
    _topBooks = top;
    _upcomingBooks = upcoming;
    _publicDomainBooks = publicDomain;
    _homeError = null;
    notifyListeners();
    return true;
  }

  Future<void> _saveHomeFeedsCache() async {
    await LocalStore.instance.putSetting(_homeFeedsCacheKey, {
      'topBooks': _booksToRaw(_topBooks),
      'upcomingBooks': _booksToRaw(_upcomingBooks),
      'publicDomainBooks': _booksToRaw(_publicDomainBooks),
    });
    await LocalStore.instance.putSetting(
      _homeFeedsCacheSavedAtKey,
      DateTime.now().toIso8601String(),
    );
  }

  bool _restoreCachedRecommendations(String cacheKey) {
    final raw = LocalStore.instance.getSetting<Object>(_recommendationsKey(cacheKey));
    final cachedBooks = _booksFromRaw(raw);
    if (cachedBooks.isEmpty) return false;
    _recommendations = cachedBooks;
    _recommendationCacheKey = cacheKey;
    _homeError = null;
    notifyListeners();
    return true;
  }

  Future<void> _saveRecommendationsCache(String cacheKey) async {
    await LocalStore.instance.putSetting(
      _recommendationsKey(cacheKey),
      _booksToRaw(_recommendations),
    );
    await LocalStore.instance.putSetting(
      _recommendationsSavedAtKey(cacheKey),
      DateTime.now().toIso8601String(),
    );
  }

  String _recommendationsKey(String cacheKey) {
    return '$_recommendationsCachePrefix:$cacheKey';
  }

  String _recommendationsSavedAtKey(String cacheKey) {
    return '$_recommendationsCachePrefix:$cacheKey:savedAt';
  }

  bool _cacheIsFresh(String savedAtKey) {
    final raw = LocalStore.instance.getSetting<Object>(savedAtKey);
    if (raw == null) return false;
    final savedAt = DateTime.tryParse('$raw');
    if (savedAt == null) return false;
    return DateTime.now().difference(savedAt) < _homeCacheMaxAge;
  }

  List<Map<String, dynamic>> _booksToRaw(List<Book> books) {
    return books.map((book) => book.toMap()).toList();
  }

  List<Book> _booksFromRaw(Object? raw) {
    if (raw is! List) return const [];
    final books = <Book>[];
    for (final item in raw) {
      if (item is! Map) continue;
      try {
        final book = Book.fromMap(Map<String, dynamic>.from(item));
        if (book.id.isNotEmpty && book.title.isNotEmpty) books.add(book);
      } catch (_) {
        // Ignore stale/corrupt cache entries and keep the rest.
      }
    }
    return books;
  }

  Future<void> _runSearch(Future<void> Function() action) async {
    _searchLoading = true;
    _error = null;
    notifyListeners();
    try {
      await action();
    } catch (error) {
      _error = '$error';
    } finally {
      _searchLoading = false;
      notifyListeners();
    }
  }

  Future<void> _runHome(Future<void> Function() action) async {
    _homeLoading = true;
    _homeError = null;
    notifyListeners();
    try {
      await action();
    } catch (error) {
      _homeError = '$error';
    } finally {
      _homeLoading = false;
      notifyListeners();
    }
  }
}
