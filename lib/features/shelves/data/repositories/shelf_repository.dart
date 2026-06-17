import '../../../../core/storage/local_store.dart';
import '../../../books/data/models/book.dart';
import '../models/user_book.dart';

class ShelfRepository {
  ShelfRepository(this._store);

  final LocalStore _store;

  Future<void> save(Book book, UserBook userBook) async {
    await _store.putBook(book);
    await _store.putUserBook(userBook);
  }

  Future<void> replaceRemoteData(List<(Book, UserBook)> items) async {
    await _store.replaceBooks(items.map((item) => item.$1).toList());
    await _store.replaceUserBooks(items.map((item) => item.$2).toList());
  }

  Future<void> saveUserBook(UserBook userBook) => _store.putUserBook(userBook);

  Future<void> saveUserBookOnly(UserBook userBook) => _store.putUserBook(userBook);

  List<UserBook> allUserBooks() => _store.getUserBooks();

  List<Book> allBooks() => _store.getAllBooks();

  List<Map<String, dynamic>> readingSessions() => _store.getReadingSessions();

  Book? bookById(String id) => _store.getBook(id);

  UserBook? userBookById(String id) => _store.getUserBook(id);

  Future<void> addReadingSession({
    required String bookId,
    required int pagesRead,
    DateTime? readAt,
  }) {
    if (pagesRead <= 0) return Future<void>.value();
    return _store.addReadingSession({
      'bookId': bookId,
      'pagesRead': pagesRead,
      'readAt': (readAt ?? DateTime.now()).toIso8601String(),
    });
  }

  Future<void> remove(String bookId) => _store.removeUserBook(bookId);
}
