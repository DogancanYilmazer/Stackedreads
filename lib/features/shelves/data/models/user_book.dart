import '../../../books/data/models/book.dart';

enum ReadingShelf { wantToRead, currentlyReading, finished, downloaded }

extension ReadingShelfX on ReadingShelf {
  String get labelKey {
    switch (this) {
      case ReadingShelf.wantToRead:
        return 'wantToRead';
      case ReadingShelf.currentlyReading:
        return 'currentlyReading';
      case ReadingShelf.finished:
        return 'finished';
      case ReadingShelf.downloaded:
        return 'downloaded';
    }
  }
}

class UserBook {
  const UserBook({
    required this.bookId,
    required this.shelf,
    required this.currentPage,
    required this.totalPages,
    required this.rating,
    required this.notes,
    required this.startedAt,
    required this.finishedAt,
    required this.updatedAt,
    required this.localFilePath,
    required this.localFileType,
    required this.isFavorite,
    required this.addedAt,
    required this.lastReadAt,
  });

  final String bookId;
  final ReadingShelf shelf;
  final int currentPage;
  final int totalPages;
  final double rating;
  final String notes;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final DateTime updatedAt;
  final String localFilePath;
  final String localFileType;
  final bool isFavorite;
  final DateTime addedAt;
  final DateTime? lastReadAt;

  double get progress {
    if (totalPages <= 0) return shelf == ReadingShelf.finished ? 1 : 0;
    return (currentPage / totalPages).clamp(0, 1).toDouble();
  }

  bool get hasLocalFile => localFilePath.trim().isNotEmpty;

  factory UserBook.fromBook(Book book, ReadingShelf shelf) {
    final now = DateTime.now();
    final knownTotalPages = book.knownPageCount;
    final isActive = shelf == ReadingShelf.currentlyReading ||
        shelf == ReadingShelf.finished;
    return UserBook(
      bookId: book.id,
      shelf: shelf,
      currentPage: shelf == ReadingShelf.finished ? knownTotalPages : 0,
      totalPages: knownTotalPages,
      rating: 0,
      notes: '',
      startedAt: shelf == ReadingShelf.currentlyReading ? now : null,
      finishedAt: shelf == ReadingShelf.finished ? now : null,
      updatedAt: now,
      localFilePath: '',
      localFileType: '',
      isFavorite: false,
      addedAt: now,
      lastReadAt: isActive ? now : null,
    );
  }

  factory UserBook.fromMap(Map<String, dynamic> map) {
    final updatedAt = _asDate(map['updatedAt']) ?? DateTime.now();
    return UserBook(
      bookId: '${map['bookId'] ?? ''}',
      shelf: ReadingShelf.values.firstWhere(
        (shelf) => shelf.name == map['shelf'],
        orElse: () => ReadingShelf.wantToRead,
      ),
      currentPage: _asInt(map['currentPage']),
      totalPages: _asInt(map['totalPages']),
      rating: _asDouble(map['rating']),
      notes: '${map['notes'] ?? ''}',
      startedAt: _asDate(map['startedAt']),
      finishedAt: _asDate(map['finishedAt']),
      updatedAt: updatedAt,
      localFilePath: '${map['localFilePath'] ?? ''}',
      localFileType: '${map['localFileType'] ?? ''}',
      isFavorite: map['isFavorite'] == true,
      addedAt: _asDate(map['addedAt']) ?? updatedAt,
      lastReadAt: _asDate(map['lastReadAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'bookId': bookId,
    'shelf': shelf.name,
    'currentPage': currentPage,
    'totalPages': totalPages,
    'rating': rating,
    'notes': notes,
    'startedAt': startedAt?.toIso8601String(),
    'finishedAt': finishedAt?.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'localFilePath': localFilePath,
    'localFileType': localFileType,
    'isFavorite': isFavorite,
    'addedAt': addedAt.toIso8601String(),
    'lastReadAt': lastReadAt?.toIso8601String(),
  };

  UserBook copyWith({
    ReadingShelf? shelf,
    int? currentPage,
    int? totalPages,
    double? rating,
    String? notes,
    DateTime? startedAt,
    DateTime? finishedAt,
    String? localFilePath,
    String? localFileType,
    bool? isFavorite,
    DateTime? addedAt,
    DateTime? lastReadAt,
    int? sortOrder,
    bool clearStartedAt = false,
    bool clearFinishedAt = false,
    bool clearLastReadAt = false,
  }) {
    return UserBook(
      bookId: bookId,
      shelf: shelf ?? this.shelf,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
      rating: rating ?? this.rating,
      notes: notes ?? this.notes,
      startedAt: clearStartedAt ? null : startedAt ?? this.startedAt,
      finishedAt: clearFinishedAt ? null : finishedAt ?? this.finishedAt,
      updatedAt: DateTime.now(),
      localFilePath: localFilePath ?? this.localFilePath,
      localFileType: localFileType ?? this.localFileType,
      isFavorite: isFavorite ?? this.isFavorite,
      addedAt: addedAt ?? this.addedAt,
      lastReadAt: clearLastReadAt ? null : lastReadAt ?? this.lastReadAt,
    );
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }

  static double _asDouble(Object? value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? 0;
  }

  static DateTime? _asDate(Object? value) {
    if (value == null || '$value'.isEmpty || value == 'null') return null;
    return DateTime.tryParse('$value');
  }
}
