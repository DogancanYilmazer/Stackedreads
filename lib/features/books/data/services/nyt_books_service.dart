import '../../../../core/config/env.dart';
import '../../../../core/network/api_client.dart';
import '../models/book.dart';

class NytBooksService {
  NytBooksService(this._apiClient);

  final ApiClient _apiClient;

  bool get isConfigured => Env.nytBooksApiKey.isNotEmpty;

  Future<List<Book>> bestSellers() async {
    if (!isConfigured) return const [];
    final data = await _apiClient.getMap(
      '${Env.nytBooksBaseUrl}/lists/current/hardcover-fiction.json',
      queryParameters: {'api-key': Env.nytBooksApiKey},
    );
    final books = (((data['results'] as Map?)?['books'] as List?) ?? const [])
        .whereType<Map>()
        .toList();
    return books.map((raw) {
      final item = Map<String, dynamic>.from(raw);
      return Book(
        id: 'nyt_${item['primary_isbn13'] ?? item['rank']}',
        title: '${item['title'] ?? 'Untitled'}',
        authors: ['${item['author'] ?? 'Unknown'}'],
        description: '${item['description'] ?? ''}',
        thumbnail: '${item['book_image'] ?? ''}',
        pageCount: 0,
        publishedDate: '',
        categories: const ['NYT Bestseller'],
        language: 'en',
        publisher: '${item['publisher'] ?? ''}',
        isbn10: '${item['primary_isbn10'] ?? ''}',
        isbn13: '${item['primary_isbn13'] ?? ''}',
        previewLink: '${item['amazon_product_url'] ?? ''}',
        infoLink: '${item['amazon_product_url'] ?? ''}',
        webReaderLink: '',
        epubDownloadLink: '',
        pdfDownloadLink: '',
        source: 'nyt_books',
      );
    }).toList();
  }
}
