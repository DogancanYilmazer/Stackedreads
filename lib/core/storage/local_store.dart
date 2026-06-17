import 'package:hive_ce_flutter/hive_flutter.dart';

import '../../features/books/data/models/book.dart';
import '../../features/goals/data/reading_goal.dart';
import '../../features/shelves/data/models/user_book.dart';

class LocalStore {
  LocalStore._();
  static final instance = LocalStore._();

  static const booksBox = 'books_box';
  static const userBooksBox = 'user_books_box';
  static const goalsBox = 'goals_box';
  static const settingsBox = 'settings_box';
  static const sessionsBox = 'reading_sessions_box';
  static const syncQueueBox = 'sync_queue_box';
  static const guestBooksBox = 'guest_books_box';
  static const guestUserBooksBox = 'guest_user_books_box';
  static const guestGoalsBox = 'guest_goals_box';

  late final Box _books;
  late final Box _userBooks;
  late final Box _goals;
  late final Box _settings;
  late final Box _sessions;
  late final Box _syncQueue;
  
  // Guest mode boxes
  late final Box _guestBooks;
  late final Box _guestUserBooks;
  late final Box _guestGoals;

  bool _ready = false;
  bool _isGuestMode = false;

  bool get isGuestMode => _isGuestMode;

  Future<void> init({bool isGuest = false}) async {
    if (_ready) return;
    _isGuestMode = isGuest;
    await Hive.initFlutter();
    _books = await Hive.openBox(booksBox);
    _userBooks = await Hive.openBox(userBooksBox);
    _goals = await Hive.openBox(goalsBox);
    _settings = await Hive.openBox(settingsBox);
    _sessions = await Hive.openBox(sessionsBox);
    _syncQueue = await Hive.openBox(syncQueueBox);
    _guestBooks = await Hive.openBox(guestBooksBox);
    _guestUserBooks = await Hive.openBox(guestUserBooksBox);
    _guestGoals = await Hive.openBox(guestGoalsBox);
    _ready = true;
  }

  Future<void> switchToGuestMode() async {
    _isGuestMode = true;
  }

  Future<void> switchToUserMode() async {
    _isGuestMode = false;
  }

  Box get _booksBox => _isGuestMode ? _guestBooks : _books;
  Box get _userBooksBox => _isGuestMode ? _guestUserBooks : _userBooks;
  Box get _goalsBox => _isGuestMode ? _guestGoals : _goals;

  Future<void> putBook(Book book) async => _booksBox.put(book.id, book.toMap());

  Future<void> replaceBooks(List<Book> books) async {
    await _booksBox.clear();
    await _booksBox.putAll({for (final book in books) book.id: book.toMap()});
  }

  Book? getBook(String id) {
    final raw = _booksBox.get(id);
    if (raw is Map) return Book.fromMap(Map<String, dynamic>.from(raw));
    return null;
  }

  List<Book> getAllBooks() => _booksBox.values
      .whereType<Map>()
      .map((item) => Book.fromMap(Map<String, dynamic>.from(item)))
      .toList();

  Future<void> putUserBook(UserBook userBook) async {
    await _userBooksBox.put(userBook.bookId, userBook.toMap());
  }

  Future<void> replaceUserBooks(List<UserBook> userBooks) async {
    await _userBooksBox.clear();
    await _userBooksBox.putAll({
      for (final userBook in userBooks) userBook.bookId: userBook.toMap(),
    });
  }

  UserBook? getUserBook(String bookId) {
    final raw = _userBooksBox.get(bookId);
    if (raw is Map) return UserBook.fromMap(Map<String, dynamic>.from(raw));
    return null;
  }

  List<UserBook> getUserBooks() =>
      _userBooksBox.values
          .whereType<Map>()
          .map((item) => UserBook.fromMap(Map<String, dynamic>.from(item)))
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  Future<void> removeUserBook(String bookId) async => _userBooksBox.delete(bookId);

  Future<void> putGoal(ReadingGoal goal) async =>
      _goalsBox.put('${goal.year}', goal.toMap());

  ReadingGoal? getGoal(int year) {
    final raw = _goalsBox.get('$year');
    if (raw is Map) return ReadingGoal.fromMap(Map<String, dynamic>.from(raw));
    return null;
  }

  Future<void> putSetting(String key, Object? value) async =>
      _settings.put(key, value);
  T? getSetting<T>(String key) => _settings.get(key) as T?;

  Future<void> enqueueSync(Map<String, dynamic> event) async {
    await _syncQueue.add(event);
  }

  List<Map<String, dynamic>> getSyncQueue() => _syncQueue.values
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList();

  Future<void> clearSyncQueue() async => _syncQueue.clear();

  Future<void> addReadingSession(Map<String, dynamic> session) async =>
      _sessions.add(session);

  List<Map<String, dynamic>> getReadingSessions() => _sessions.values
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList();
}
