import '../../../../core/config/env.dart';
import '../../../../core/network/api_client.dart';
import '../models/book.dart';

class DBooksService {
  DBooksService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<Book>> search(
    String query, {
    int limit = 20,
    bool includeDetails = false,
  }) async {
    try {
      final cleanQuery = query.trim().isEmpty ? 'fiction' : query.trim();
      final data = await _apiClient.getMap(
        '${Env.dbooksBaseUrl}/search/${Uri.encodeComponent(cleanQuery)}',
      );
      final books = (data['books'] as List? ?? const [])
          .whereType<Map>()
          .take(limit.clamp(1, 100).toInt())
          .toList();
      final results = books
          .map((item) => Book.fromDBooks(Map<String, dynamic>.from(item)))
          .toList();

      if (!includeDetails) return results;

      final detailed = <Book>[];
      for (final book in results) {
        detailed.add(await details(book.id) ?? book);
      }
      return detailed;
    } catch (_) {
      return const [];
    }
  }

  Future<Book?> details(String id) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return null;
    try {
      final data = await _apiClient.getMap(
        '${Env.dbooksBaseUrl}/book/${Uri.encodeComponent(cleanId)}',
      );
      if ('${data['status'] ?? ''}'.toLowerCase() == 'error') return null;
      return Book.fromDBooks(data);
    } catch (_) {
      return null;
    }
  }

  Future<Book?> byIsbn(String isbn) async {
    final cleanIsbn = isbn.replaceAll(RegExp(r'[^0-9Xx]'), '');
    if (cleanIsbn.isEmpty) return null;
    final direct = await details(cleanIsbn);
    if (direct != null) return direct;
    final results = await search(cleanIsbn, limit: 1, includeDetails: true);
    return results.isEmpty ? null : results.first;
  }
}
