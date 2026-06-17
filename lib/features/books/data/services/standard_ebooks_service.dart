import '../../../../core/network/api_client.dart';
import '../models/book.dart';

/// Fetches the Standard Ebooks "new releases" Atom feed and parses it into
/// [Book] objects with EPUB download links.
///
/// The feed only contains the latest ~15 releases, but the editions are
/// high-quality and reliably hosted.
class StandardEbooksService {
  StandardEbooksService(this._apiClient);

  final ApiClient _apiClient;
  static const String _feedUrl =
      'https://standardebooks.org/feeds/atom/new-releases';

  Future<List<Book>> fetchNewReleases() async {
    try {
      final xml = await _apiClient.getString(_feedUrl);
      return _parseAtom(xml);
    } catch (_) {
      return const [];
    }
  }

  List<Book> _parseAtom(String xml) {
    final books = <Book>[];
    final entryRegex = RegExp(r'<entry>(.*?)</entry>', dotAll: true);
    final entries = entryRegex.allMatches(xml);

    for (final entryMatch in entries) {
      final entry = entryMatch.group(1) ?? '';

      final title = _extractTag(entry, 'title');
      final id = _extractTag(entry, 'id');
      final author = _extractAuthor(entry);
      final summary = _extractTag(entry, 'summary');

      // Look for the "Recommended compatible epub" link first
      var epubUrl = _extractLinkByTitle(entry, 'Recommended compatible epub');
      // Fallback: any epub+zip link
      if (epubUrl.isEmpty) {
        epubUrl = _extractLinkByType(entry, 'application/epub+zip');
      }

      if (epubUrl.isNotEmpty && id.isNotEmpty && title.isNotEmpty) {
        books.add(
          Book(
            id: 'se_${_safeId(id)}',
            title: _unescapeXml(title),
            authors: author.isNotEmpty ? [author] : const [],
            description:
                summary.isNotEmpty ? summary : 'Public-domain book from Standard Ebooks.',
            thumbnail: '',
            pageCount: 0,
            publishedDate: '',
            categories: const [],
            language: 'en',
            publisher: 'Standard Ebooks',
            isbn10: '',
            isbn13: '',
            previewLink: id,
            infoLink: id,
            webReaderLink: '',
            epubDownloadLink: epubUrl,
            pdfDownloadLink: '',
            source: 'standard_ebooks',
          ),
        );
      }
    }
    return books;
  }

  String _extractTag(String xml, String tag) {
    final match = RegExp('<$tag>(.*?)</$tag>', dotAll: true).firstMatch(xml);
    return _unescapeXml(match?.group(1)?.trim() ?? '');
  }

  String _extractAuthor(String xml) {
    final match = RegExp(
      r'<author>.*?<name>(.*?)</name>.*?</author>',
      dotAll: true,
    ).firstMatch(xml);
    return _unescapeXml(match?.group(1)?.trim() ?? '');
  }

  String _extractLinkByTitle(String xml, String titleAttr) {
    // Match: <link ... title="..." ... href="..." ... />
    final pattern =
        '<link[^>]*title="${RegExp.escape(titleAttr)}"[^>]*href="([^"]*)"[^>]*/?>';
    var match = RegExp(pattern, dotAll: true).firstMatch(xml);
    if (match != null) return match.group(1) ?? '';

    // Try reversed attribute order
    final pattern2 =
        '<link[^>]*href="([^"]*)"[^>]*title="${RegExp.escape(titleAttr)}"[^>]*/?>';
    match = RegExp(pattern2, dotAll: true).firstMatch(xml);
    return match?.group(1) ?? '';
  }

  String _extractLinkByType(String xml, String typeAttr) {
    final pattern =
        '<link[^>]*type="${RegExp.escape(typeAttr)}"[^>]*href="([^"]*)"[^>]*/?>';
    var match = RegExp(pattern, dotAll: true).firstMatch(xml);
    if (match != null) return match.group(1) ?? '';

    final pattern2 =
        '<link[^>]*href="([^"]*)"[^>]*type="${RegExp.escape(typeAttr)}"[^>]*/?>';
    match = RegExp(pattern2, dotAll: true).firstMatch(xml);
    return match?.group(1) ?? '';
  }

  String _safeId(String value) {
    return value
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
  }

  String _unescapeXml(String text) {
    return text
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'");
  }
}
