import 'package:flutter_dotenv/flutter_dotenv.dart';

class Env {
  const Env._();

  static String get appName => dotenv.get('APP_NAME', fallback: 'StackedReads');
  static String get appEnv => dotenv.get('APP_ENV', fallback: 'dev');

  // Google Books
  static String get googleBooksBaseUrl => dotenv.get(
    'GOOGLE_BOOKS_BASE_URL',
    fallback: 'https://www.googleapis.com/books/v1',
  );
  static String get googleBooksApiKey => dotenv.get(
    'GOOGLE_BOOKS_API_KEY',
    fallback: '',
  );

  // Open Library
  static String get openLibraryBaseUrl => dotenv.get(
    'OPEN_LIBRARY_BASE_URL',
    fallback: 'https://openlibrary.org',
  );

  // Gutendex
  static String get gutendexBaseUrl => dotenv.get(
    'GUTENDEX_BASE_URL',
    fallback: 'https://gutendex.com',
  );

  // NYT Books
  static String get nytBooksBaseUrl => dotenv.get(
    'NYT_BOOKS_BASE_URL',
    fallback: 'https://api.nytimes.com/svc/books/v3',
  );
  static String get nytBooksApiKey => dotenv.get(
    'NYT_BOOKS_API_KEY',
    fallback: '',
  );

  // DBooks
  static String get dbooksBaseUrl => dotenv.get(
    'DBOOKS_BASE_URL',
    fallback: 'https://www.dbooks.org/api',
  );
}
