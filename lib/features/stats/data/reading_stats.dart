import '../../shelves/data/models/user_book.dart';

class ReadingStats {
  const ReadingStats({
    required this.booksCompletedThisYear,
    required this.pagesRead,
    required this.pagesReadToday,
    required this.averageRating,
    required this.currentlyReading,
    required this.finishedAllTime,
    required this.favoriteCount,
    required this.libraryCount,
    required this.readingStreakDays,
  });

  final int booksCompletedThisYear;
  final int pagesRead;
  final int pagesReadToday;
  final double averageRating;
  final int currentlyReading;
  final int finishedAllTime;
  final int favoriteCount;
  final int libraryCount;
  final int readingStreakDays;

  factory ReadingStats.fromBooks(
    List<UserBook> books, {
    DateTime? now,
    List<Map<String, dynamic>> readingSessions = const [],
  }) {
    final date = now ?? DateTime.now();
    final finished = books
        .where((book) => book.shelf == ReadingShelf.finished)
        .toList();
    final finishedThisYear = finished
        .where((book) => book.finishedAt?.year == date.year)
        .toList();
    final ratings = books
        .where((book) => book.rating > 0)
        .map((book) => book.rating)
        .toList();
    final average = ratings.isEmpty
        ? 0.0
        : ratings.reduce((a, b) => a + b) / ratings.length;
    final sessionsByDate = _pagesByDate(readingSessions);
    final today = _dateOnly(date);

    return ReadingStats(
      booksCompletedThisYear: finishedThisYear.length,
      pagesRead: books.fold<int>(
        0,
        (sum, book) =>
            sum +
            book.currentPage
                .clamp(
                  0,
                  book.totalPages <= 0 ? book.currentPage : book.totalPages,
                )
                .toInt(),
      ),
      pagesReadToday: sessionsByDate[today] ?? 0,
      averageRating: average,
      currentlyReading: books
          .where((book) => book.shelf == ReadingShelf.currentlyReading)
          .length,
      finishedAllTime: finished.length,
      favoriteCount: books.where((book) => book.isFavorite).length,
      libraryCount: books.length,
      readingStreakDays: _streakDays(sessionsByDate, today),
    );
  }

  Object? get booksCompletedThisMonth => null;

  static Map<DateTime, int> _pagesByDate(
    List<Map<String, dynamic>> readingSessions,
  ) {
    final out = <DateTime, int>{};
    for (final session in readingSessions) {
      final readAt = _asDate(session['readAt']);
      if (readAt == null) continue;
      final day = _dateOnly(readAt);
      out[day] = (out[day] ?? 0) + _asInt(session['pagesRead']);
    }
    return out;
  }

  static int _streakDays(Map<DateTime, int> sessionsByDate, DateTime today) {
    var cursor = today;
    if ((sessionsByDate[cursor] ?? 0) <= 0) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    var streak = 0;
    while ((sessionsByDate[cursor] ?? 0) > 0) {
      streak += 1;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }

  static DateTime? _asDate(Object? value) {
    if (value == null || '$value'.isEmpty || value == 'null') return null;
    return DateTime.tryParse('$value');
  }
}
