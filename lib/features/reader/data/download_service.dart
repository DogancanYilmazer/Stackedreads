import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/network/api_client.dart';
import '../../books/data/models/book.dart';
import '../../books/data/services/archive_org_service.dart';
import '../../books/data/services/dbooks_service.dart';
import '../../books/data/services/google_books_service.dart';
import '../../books/data/services/gutendex_service.dart';
import '../../books/data/services/open_library_service.dart';
import '../../books/data/services/standard_ebooks_service.dart';

typedef _DownloadCandidate = ({String url, String fileType});

class DownloadResult {
  const DownloadResult({required this.path, required this.fileType});
  final String path;
  final String fileType;
}

class DownloadService {
  DownloadService(this._apiClient);

  final ApiClient _apiClient;
  late final DBooksService _dBooksService = DBooksService(_apiClient);
  late final OpenLibraryService _openLibraryService = OpenLibraryService(_apiClient);
  late final GutendexService _gutendexService = GutendexService(_apiClient);
  late final ArchiveOrgService _archiveOrgService = ArchiveOrgService(_apiClient);
  late final GoogleBooksService _googleBooksService = GoogleBooksService(_apiClient);
  late final StandardEbooksService _standardEbooksService =
      StandardEbooksService(_apiClient);

  Future<DownloadResult> download(Book book) async {
    final dir = await getApplicationDocumentsDirectory();
    final safeId = _safeFilePart(book.id.isEmpty ? book.title : book.id);
    final safeTitle = _safeFilePart(book.title);
    final candidates = <_DownloadCandidate>[];

    void addCandidate(String url, String fileType) {
      var normalizedType = fileType.toLowerCase();
      // Archive.org uses .lcpdf extension for some PDFs — treat as PDF
      if (normalizedType == 'lcpdf') normalizedType = 'pdf';
      if (url.trim().isEmpty ||
          (normalizedType != 'epub' && normalizedType != 'pdf')) {
        return;
      }
      final candidate = (url: url.trim(), fileType: normalizedType);
      final alreadyAdded = candidates.any(
        (item) =>
            item.url == candidate.url && item.fileType == candidate.fileType,
      );
      if (!alreadyAdded) candidates.add(candidate);
    }

    void addBookCandidates(Book candidateBook) {
      addCandidate(candidateBook.epubDownloadLink, 'epub');
      addCandidate(candidateBook.pdfDownloadLink, 'pdf');
    }

    // 1. Kitabın kendi linklerini dene (her kaynak için)
    addBookCandidates(book);

    // 2. ISBN ile tüm servislerde ara — Google Books ilk sırada
    if (candidates.isEmpty) {
      final isbnCandidates = [book.isbn13, book.isbn10]
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty)
          .toList();

      for (final isbn in isbnCandidates) {
        // Google Books ilk — geniş katalog, hızlı yanıt
        final googleMatch = await _googleBooksService.byIsbn(isbn);
        if (googleMatch != null) {
          addBookCandidates(googleMatch);
        }
        if (candidates.isNotEmpty) break;

        final dBooksMatch = await _dBooksService.byIsbn(isbn);
        if (dBooksMatch != null) {
          addBookCandidates(dBooksMatch);
        }
        if (candidates.isNotEmpty) break;

        final openLibraryMatch =
            await _openLibraryService.byIsbnForDownload(isbn);
        if (openLibraryMatch != null) {
          addBookCandidates(openLibraryMatch);
        }
        if (candidates.isNotEmpty) break;

        final gutendexResults = await _gutendexService.searchPublicDomain(
          isbn,
          limit: 3,
        );
        for (final item in gutendexResults) {
          addBookCandidates(item);
          if (candidates.isNotEmpty) break;
        }
        if (candidates.isNotEmpty) break;

        final archiveOrgMatch = await _archiveOrgService.byIsbn(isbn);
        if (archiveOrgMatch != null) {
          addBookCandidates(archiveOrgMatch);
        }
        if (candidates.isNotEmpty) break;
      }
    }

    // 3. Başlık + yazar ile tüm servislerde ara
    if (candidates.isEmpty) {
      final searchQuery = [book.title, book.authorLine]
          .where((item) => item.trim().isNotEmpty)
          .join(' ')
          .trim();

      if (searchQuery.isNotEmpty) {
        final dBooksResults = await _dBooksService.search(
          searchQuery,
          limit: 5,
          includeDetails: true,
        );
        for (final item in dBooksResults) {
          addBookCandidates(item);
          if (candidates.isNotEmpty) break;
        }

        if (candidates.isEmpty) {
          final openLibraryResults =
              await _openLibraryService.searchForDownload(searchQuery);
          for (final item in openLibraryResults) {
            addBookCandidates(item);
            if (candidates.isNotEmpty) break;
          }
        }

        if (candidates.isEmpty) {
          final gutendexResults = await _gutendexService.searchPublicDomain(
            book.title,
            limit: 5,
          );
          for (final item in gutendexResults) {
            addBookCandidates(item);
            if (candidates.isNotEmpty) break;
          }
        }

        if (candidates.isEmpty) {
          final archiveOrgMatch = await _archiveOrgService.byTitleAuthor(
            book.title,
            book.authorLine,
          );
          if (archiveOrgMatch != null) {
            addBookCandidates(archiveOrgMatch);
          }
        }

        if (candidates.isEmpty) {
          final googleResults = await _googleBooksService.search(
            query: searchQuery,
            maxResults: 5,
            fullProjection: true,
          );
          for (final item in googleResults) {
            addBookCandidates(item);
            if (candidates.isNotEmpty) break;
          }
        }

        if (candidates.isEmpty) {
          final seBooks = await _standardEbooksService.fetchNewReleases();
          for (final item in seBooks) {
            if (_isMatch(item, book.title, book.authorLine)) {
              addBookCandidates(item);
              if (candidates.isNotEmpty) break;
            }
          }
        }
      }
    }

    if (candidates.isEmpty) {
      throw const DownloadException(
        'This book does not expose a legal download link.',
      );
    }

    DownloadException? lastError;
    for (final candidate in candidates) {
      final file = File(
        '${dir.path}/${safeId}_$safeTitle.${candidate.fileType}',
      );
      try {
        await _downloadAndValidate(candidate.url, file, candidate.fileType);
        return DownloadResult(path: file.path, fileType: candidate.fileType);
      } on DioException catch (error) {
        lastError = DownloadException(_messageFor(error));
      } on DownloadException catch (error) {
        lastError = error;
      }
    }

    throw lastError ?? const DownloadException('Download failed.');
  }

  Future<void> _downloadAndValidate(
    String url,
    File file,
    String fileType,
  ) async {
    await _apiClient.download(url, file.path);

    // Check file size first
    final fileSize = await file.length();
    if (fileSize < 100) {
      await file.delete();
      throw DownloadException(
        'Downloaded file is too small (${fileSize}B). The source may not have the actual book file.',
      );
    }

    RandomAccessFile? raf;
    try {
      raf = await file.open();
      final header = await raf.read(16);

      if (fileType == 'epub') {
        final isZip =
            header.length >= 2 && header[0] == 0x50 && header[1] == 0x4B;
        if (!isZip) {
          // Try to detect what we actually got
          String detected = 'unknown';
          if (header.isNotEmpty) {
            final preview = String.fromCharCodes(
              header.where((b) => b >= 32 && b < 127).take(16),
            );
            detected = preview.isEmpty ? 'binary' : preview;
          }
          throw DownloadException(
            'Downloaded file is not a valid EPUB (got: $detected). The source may be unavailable.',
          );
        }
      }
      if (fileType == 'pdf') {
        final isPdf =
            header.length >= 4 &&
            header[0] == 0x25 &&
            header[1] == 0x50 &&
            header[2] == 0x44 &&
            header[3] == 0x46;
        if (!isPdf) {
          String detected = 'unknown';
          if (header.isNotEmpty) {
            final preview = String.fromCharCodes(
              header.where((b) => b >= 32 && b < 127).take(16),
            );
            detected = preview.isEmpty ? 'binary' : preview;
          }
          throw DownloadException(
            'Downloaded file is not a valid PDF (got: $detected). The source may be unavailable.',
          );
        }
      }
    } catch (error) {
      if (await file.exists()) {
        try {
          await file.delete();
        } catch (_) {}
      }
      if (error is DownloadException) rethrow;
      throw DownloadException('Download validation failed: $error');
    } finally {
      if (raf != null) {
        await raf.close();
      }
    }
  }

  String _messageFor(DioException error) {
    final status = error.response?.statusCode;
    if (status != null) {
      return 'Download failed with HTTP $status.';
    }
    return error.message ?? 'Download failed.';
  }

  String _safeFilePart(String value) {
    final safe = value
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '')
        .toLowerCase();
    return safe.isEmpty ? 'book' : safe;
  }

  bool _isMatch(Book candidate, String title, String author) {
    final cTitle = candidate.title.toLowerCase();
    final cAuthor = candidate.authorLine.toLowerCase();
    final qTitle = title.toLowerCase().trim();
    final qAuthor = author.toLowerCase().trim();

    final titleMatch =
        cTitle.contains(qTitle) || qTitle.isNotEmpty && qTitle.contains(cTitle);
    final authorMatch = qAuthor.isEmpty ||
        cAuthor.contains(qAuthor) ||
        qAuthor.contains(cAuthor);
    return titleMatch && authorMatch;
  }
}

class DownloadException implements Exception {
  const DownloadException(this.message);

  final String message;

  @override
  String toString() => message;
}
