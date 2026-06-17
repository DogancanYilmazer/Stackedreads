import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../books/data/models/book.dart';
import '../../shelves/data/models/user_book.dart';

class FirebaseSyncService {
  FirebaseSyncService({FirebaseFirestore? firestore})
    : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  Future<void> upsertUserBook({
    required String uid,
    required Book book,
    required UserBook userBook,
  }) async {
    try {
      final doc = _firestore
          .collection('users')
          .doc(uid)
          .collection('books')
          .doc(book.id);
      final remoteUserBook = _withoutLocalDownload(userBook);
      debugPrint('Writing to path: users/$uid/books/${book.id}');
      await doc.set({
        'book': book.toMap(),
        'userBook': remoteUserBook.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint('Successfully wrote book to Firebase');
    } catch (e) {
      debugPrint('Error in upsertUserBook: $e');
      rethrow;
    }
  }

  Future<List<(Book, UserBook)>> fetchUserBooks({required String uid}) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('books')
          .get();

      final items = <(Book, UserBook)>[];
      for (final doc in snapshot.docs) {
        final data = doc.data();
        if (data['deletedAt'] != null) continue;

        final rawBook = data['book'];
        final rawUserBook = data['userBook'];
        if (rawBook is! Map || rawUserBook is! Map) continue;

        final book = Book.fromMap(Map<String, dynamic>.from(rawBook));
        final userBook = _withoutLocalDownload(
          UserBook.fromMap(Map<String, dynamic>.from(rawUserBook)),
        );
        items.add((book, userBook));
      }

      debugPrint('Fetched ${items.length} remote shelf records for $uid');
      return items;
    } catch (e) {
      debugPrint('Error fetching user books: $e');
      rethrow;
    }
  }

  UserBook _withoutLocalDownload(UserBook userBook) {
    final shelf = userBook.shelf == ReadingShelf.downloaded
        ? (userBook.currentPage > 0
            ? ReadingShelf.currentlyReading
            : ReadingShelf.wantToRead)
        : userBook.shelf;
    return UserBook(
      bookId: userBook.bookId,
      shelf: shelf,
      currentPage: userBook.currentPage,
      totalPages: userBook.totalPages,
      rating: userBook.rating,
      notes: userBook.notes,
      startedAt: userBook.startedAt,
      finishedAt: userBook.finishedAt,
      updatedAt: userBook.updatedAt,
      localFilePath: '',
      localFileType: '',
      isFavorite: userBook.isFavorite,
      addedAt: userBook.addedAt,
      lastReadAt: userBook.lastReadAt,
    );
  }

  Future<void> removeUserBook({
    required String uid,
    required String bookId,
  }) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .collection('books')
        .doc(bookId)
        .set({
          'deletedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }
}
