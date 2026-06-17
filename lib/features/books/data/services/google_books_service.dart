import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/config/env.dart';
import '../../../../core/network/api_client.dart';
import '../models/book.dart';

class GoogleBooksService {
  GoogleBooksService(this._apiClient);

  final ApiClient _apiClient;
  int _lastTotalItems = 0;

  int get lastTotalItems => _lastTotalItems;

  Future<List<Book>> search({
    required String query,
    int maxResults = 20,
    String? orderBy,
    String? filter,
    String? langRestrict,
    bool showPreorders = false,
    bool fullProjection = false,
  }) async {
    final params = <String, dynamic>{
      'q': query.trim().isEmpty ? 'subject:fiction' : query.trim(),
      'maxResults': maxResults.clamp(1, 40),
      'printType': 'books',
      // Search results use the lighter projection by default. Metadata
      // enrichment requests can opt into the full projection for accurate
      // page counts, descriptions and identifiers.
      'projection': fullProjection ? 'full' : 'lite',
    };
    if (orderBy != null) params['orderBy'] = orderBy;
    if (filter != null) params['filter'] = filter;
    if (langRestrict != null && langRestrict.isNotEmpty) {
      params['langRestrict'] = langRestrict;
    }
    if (showPreorders) params['showPreorders'] = true;

    final data = await _getVolumesWithQuotaFallback(params);
    _lastTotalItems = (data['totalItems'] as int? ?? 0);
    final items = (data['items'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    return items
        .map((item) => Book.fromGoogle(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<Map<String, dynamic>> _getVolumesWithQuotaFallback(
    Map<String, dynamic> params,
  ) async {
    final url = '${Env.googleBooksBaseUrl}/volumes';
    final apiKey = Env.googleBooksApiKey.trim();
    debugPrint('[GoogleBooks] API key present: ${apiKey.isNotEmpty}');

    try {
      return await _apiClient.getMap(
        url,
        queryParameters: {
          ...params,
          if (apiKey.isNotEmpty) 'key': apiKey,
        },
      );
    } on DioException catch (error) {
      final statusCode = error.response?.statusCode;

      // 429 is a quota/rate-limit response. If the configured key is exhausted,
      // retry once without the key because Google Books public volume search can
      // still work for basic searches without an API key.
      if (statusCode == 429 && apiKey.isNotEmpty) {
        try {
          return await _apiClient.getMap(url, queryParameters: params);
        } on DioException catch (_) {
          throw ApiException(
            'Google Books arama kotası doldu veya çok sık istek gönderildi. Biraz sonra tekrar deneyin ya da Google Books API anahtarını yenileyin.',
            statusCode: 429,
          );
        }
      }

      if (statusCode == 429) {
        throw ApiException(
          'Google Books arama kotası doldu veya çok sık istek gönderildi. Biraz sonra tekrar deneyin.',
          statusCode: 429,
        );
      }

      if (statusCode == 403) {
        throw ApiException(
          'Google Books API anahtarı yetkisiz veya kısıtlı görünüyor. API anahtarı ayarlarını kontrol edin.',
          statusCode: 403,
        );
      }

      rethrow;
    }
  }

  Future<Book?> byIsbn(String isbn) async {
    final cleanIsbn = isbn.replaceAll(RegExp(r'[^0-9Xx]'), '').toLowerCase();
    // First try free-ebooks filter for downloadable content
    var results = await search(
      query: 'isbn:$cleanIsbn',
      maxResults: 5,
      fullProjection: true,
      filter: 'free-ebooks',
    );
    // Fallback to full view if no free ebooks found
    if (results.isEmpty) {
      results = await search(
        query: 'isbn:$cleanIsbn',
        maxResults: 5,
        fullProjection: true,
        filter: 'full',
      );
    }
    // Last fallback: no filter
    if (results.isEmpty) {
      results = await search(
        query: 'isbn:$cleanIsbn',
        maxResults: 5,
        fullProjection: true,
      );
    }
    if (results.isEmpty) return null;
    for (final book in results) {
      final identifiers = {book.isbn13, book.isbn10}
          .map((value) => value.replaceAll(RegExp(r'[^0-9Xx]'), '').toLowerCase())
          .where((value) => value.isNotEmpty);
      if (identifiers.contains(cleanIsbn)) return book;
    }
    return results.first;
  }
}
