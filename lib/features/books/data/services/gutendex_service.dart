import '../../../../core/config/env.dart';
import '../../../../core/network/api_client.dart';
import '../models/book.dart';

class GutendexService {
  GutendexService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<Book>> searchPublicDomain(String query, {int limit = 20}) async {
    final data = await _apiClient.getMap(
      '${Env.gutendexBaseUrl}/books',
      queryParameters: {
        if (query.trim().isNotEmpty) 'search': query.trim(),
        'mime_type': 'application',
      },
    );
    final results = (data['results'] as List? ?? const [])
        .whereType<Map>()
        .take(limit)
        .toList();
    return results
        .map((item) => Book.fromGutendex(Map<String, dynamic>.from(item)))
        .toList();
  }
}
