import '../../../../core/network/api_client.dart';
import '../models/book.dart';

class ArchiveOrgService {
  ArchiveOrgService(this._apiClient);

  final ApiClient _apiClient;
  static const String _baseUrl = 'https://archive.org';

  Future<List<Book>> search(String query, {int limit = 10}) async {
    try {
      final cleanQuery = query.trim().isEmpty ? 'fiction' : query.trim();
      final data = await _apiClient.getMap(
        '$_baseUrl/advancedsearch.php',
        queryParameters: {
          'q': cleanQuery,
          'fl[]': ['identifier', 'title', 'creator'],
          'output': 'json',
          'rows': limit.clamp(1, 50),
        },
      );
      final docs = (data['response']?['docs'] as List? ?? const [])
          .whereType<Map>()
          .toList();

      final results = <Book>[];
      for (final doc in docs) {
        final identifier = '${doc['identifier'] ?? ''}';
        if (identifier.isEmpty) continue;
        final book = await details(identifier);
        if (book != null) results.add(book);
      }
      return results;
    } catch (e) {
      return const [];
    }
  }

  Future<Book?> details(String identifier) async {
    final cleanId = identifier.trim();
    if (cleanId.isEmpty) return null;
    try {
      final data = await _apiClient.getMap(
        '$_baseUrl/metadata/$cleanId',
      );
      return Book.fromArchiveOrg(data, cleanId);
    } catch (e) {
      return null;
    }
  }

  Future<Book?> byIsbn(String isbn) async {
    final cleanIsbn = isbn.replaceAll(RegExp(r'[^0-9Xx]'), '');
    if (cleanIsbn.isEmpty) return null;
    try {
      final data = await _apiClient.getMap(
        '$_baseUrl/advancedsearch.php',
        queryParameters: {
          'q': 'isbn:$cleanIsbn',
          'fl[]': ['identifier', 'title', 'creator'],
          'output': 'json',
          'rows': 3,
        },
      );
      final docs = (data['response']?['docs'] as List? ?? const [])
          .whereType<Map>()
          .toList();
      for (final doc in docs) {
        final identifier = '${doc['identifier'] ?? ''}';
        if (identifier.isEmpty) continue;
        final book = await details(identifier);
        if (book != null && book.canDownload) return book;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<Book?> byTitleAuthor(String title, String author) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) return null;

    // 1. Try strict fielded search first
    final strictResult = await _strictTitleAuthorSearch(cleanTitle, author);
    if (strictResult != null) return strictResult;

    // 2. Fall back to a loose general search
    return _looseTitleAuthorSearch(cleanTitle, author);
  }

  Future<Book?> _strictTitleAuthorSearch(String cleanTitle, String author) async {
    final queryParts = <String>[];
    queryParts.add('title:"$cleanTitle"');
    final cleanAuthor = author.trim();
    if (cleanAuthor.isNotEmpty && cleanAuthor != 'Unknown author') {
      queryParts.add('creator:"$cleanAuthor"');
    }

    try {
      final data = await _apiClient.getMap(
        '$_baseUrl/advancedsearch.php',
        queryParameters: {
          'q': queryParts.join(' AND '),
          'fl[]': ['identifier', 'title', 'creator'],
          'output': 'json',
          'rows': 5,
        },
      );
      final docs = (data['response']?['docs'] as List? ?? const [])
          .whereType<Map>()
          .toList();
      for (final doc in docs) {
        final identifier = '${doc['identifier'] ?? ''}';
        if (identifier.isEmpty) continue;
        final book = await details(identifier);
        if (book != null && book.canDownload) return book;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<Book?> _looseTitleAuthorSearch(String cleanTitle, String author) async {
    final queryParts = <String>[cleanTitle];
    final cleanAuthor = author.trim();
    if (cleanAuthor.isNotEmpty && cleanAuthor != 'Unknown author') {
      queryParts.add(cleanAuthor);
    }

    try {
      final data = await _apiClient.getMap(
        '$_baseUrl/advancedsearch.php',
        queryParameters: {
          'q': queryParts.join(' '),
          'fl[]': ['identifier', 'title', 'creator'],
          'output': 'json',
          'rows': 5,
        },
      );
      final docs = (data['response']?['docs'] as List? ?? const [])
          .whereType<Map>()
          .toList();
      for (final doc in docs) {
        final identifier = '${doc['identifier'] ?? ''}';
        if (identifier.isEmpty) continue;
        final book = await details(identifier);
        if (book != null && book.canDownload) return book;
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}
