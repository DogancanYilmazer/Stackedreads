import '../../../../core/config/env.dart';
import '../../../../core/network/api_client.dart';
import '../models/book.dart';
import 'archive_org_service.dart';

class OpenLibraryService {
  OpenLibraryService(this._apiClient);

  final ApiClient _apiClient;
  late final ArchiveOrgService _archiveOrgService = ArchiveOrgService(_apiClient);

  Future<List<Book>> search(String query, {int limit = 20}) async {
    final data = await _apiClient.getMap(
      '${Env.openLibraryBaseUrl}/search.json',
      queryParameters: {'q': query, 'limit': limit},
    );
    final docs = (data['docs'] as List? ?? const []).whereType<Map>().toList();
    return docs
        .map((doc) => Book.fromOpenLibraryDoc(Map<String, dynamic>.from(doc)))
        .toList();
  }

  Future<Book?> byIsbn(String isbn) async {
    final data = await _apiClient.getMap(
      '${Env.openLibraryBaseUrl}/search.json',
      queryParameters: {'isbn': isbn, 'limit': 1},
    );
    final docs = (data['docs'] as List? ?? const []).whereType<Map>().toList();
    if (docs.isEmpty) return null;
    return Book.fromOpenLibraryDoc(Map<String, dynamic>.from(docs.first));
  }

  /// Searches Open Library and tries to resolve Internet Archive identifiers
  /// (the [ia] field) into actual downloadable books via Archive.org.
  Future<List<Book>> searchForDownload(String query, {int limit = 5}) async {
    try {
      final data = await _apiClient.getMap(
        '${Env.openLibraryBaseUrl}/search.json',
        queryParameters: {'q': query, 'limit': limit},
      );
      final docs = (data['docs'] as List? ?? const [])
          .whereType<Map>()
          .toList();
      final results = <Book>[];
      for (final doc in docs) {
        final iaList = (doc['ia'] as List? ?? const [])
            .map((e) => '$e')
            .where((e) => e.isNotEmpty)
            .toList();
        for (final ia in iaList.take(2)) {
          try {
            final book = await _archiveOrgService.details(ia);
            if (book != null && book.canDownload) {
              results.add(book);
              break;
            }
          } catch (_) {
            // Ignore individual IA fetch failures
          }
        }
      }
      return results;
    } catch (_) {
      return const [];
    }
  }

  /// Looks up an ISBN on Open Library and tries to resolve the first
  /// Internet Archive identifier into a downloadable book.
  Future<Book?> byIsbnForDownload(String isbn) async {
    try {
      final data = await _apiClient.getMap(
        '${Env.openLibraryBaseUrl}/search.json',
        queryParameters: {'isbn': isbn, 'limit': 3},
      );
      final docs = (data['docs'] as List? ?? const [])
          .whereType<Map>()
          .toList();
      for (final doc in docs) {
        final iaList = (doc['ia'] as List? ?? const [])
            .map((e) => '$e')
            .where((e) => e.isNotEmpty)
            .toList();
        for (final ia in iaList.take(2)) {
          try {
            final book = await _archiveOrgService.details(ia);
            if (book != null && book.canDownload) return book;
          } catch (_) {
            // Ignore individual IA fetch failures
          }
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
