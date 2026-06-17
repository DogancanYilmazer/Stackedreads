class Book {
  const Book({
    required this.id,
    required this.title,
    required this.authors,
    required this.description,
    required this.thumbnail,
    required this.pageCount,
    required this.publishedDate,
    required this.categories,
    required this.language,
    required this.publisher,
    required this.isbn10,
    required this.isbn13,
    required this.previewLink,
    required this.infoLink,
    required this.webReaderLink,
    required this.epubDownloadLink,
    required this.pdfDownloadLink,
    required this.source,
  });

  final String id;
  final String title;
  final List<String> authors;
  final String description;
  final String thumbnail;
  final int pageCount;
  final String publishedDate;
  final List<String> categories;
  final String language;
  final String publisher;
  final String isbn10;
  final String isbn13;
  final String previewLink;
  final String infoLink;
  final String webReaderLink;
  final String epubDownloadLink;
  final String pdfDownloadLink;
  final String source;

  String get authorLine =>
      authors.isEmpty ? 'Unknown author' : authors.join(', ');
  String get mainCategory => categories.isEmpty ? 'General' : categories.first;
  bool get canDownload =>
      epubDownloadLink.isNotEmpty || pdfDownloadLink.isNotEmpty;

  /// Page counts of 0 or 1 are usually missing/bogus metadata from upstream
  /// book APIs. Use [knownPageCount] for progress and UI, and keep
  /// [effectivePageCount] only for readers that must open at a concrete page.
  bool get hasKnownPageCount => pageCount > 1;
  int get knownPageCount => hasKnownPageCount ? pageCount : 0;
  int get effectivePageCount => pageCount <= 0 ? 1 : pageCount;

  String get categoryLabelKey {
    final text = categories.join(' ').toLowerCase().trim();
    bool has(String value) => text.contains(value);
    if (text.isEmpty) return 'categoryGeneral';
    if (has('comic') || has('graphic novel') || has('manga')) {
      return 'categoryComics';
    }
    if (has('young adult') || has('juvenile') || has('children')) {
      return 'categoryYoungAdult';
    }
    if (has('science fiction') || has('sci-fi') || has('scifi')) {
      return 'categorySciFi';
    }
    if (has('fantasy')) return 'categoryFantasy';
    if (has('romance')) return 'categoryRomance';
    if (has('mystery') || has('thriller') || has('crime')) {
      return 'categoryMystery';
    }
    if (has('history') || has('historical')) return 'categoryHistory';
    if (has('biography') || has('memoir')) return 'categoryBiography';
    if (has('business') || has('economics') || has('finance')) {
      return 'categoryBusiness';
    }
    if (has('self-help') ||
        has('self help') ||
        has('psychology') ||
        has('health')) {
      return 'categoryPersonalGrowth';
    }
    if (has('computer') ||
        has('programming') ||
        has('technology') ||
        has('software')) {
      return 'categoryTechnology';
    }
    if (has('poetry')) return 'categoryPoetry';
    if (has('fiction') || has('literature') || has('novel')) {
      return 'categoryFiction';
    }
    if (has('nonfiction') ||
        has('non-fiction') ||
        has('reference') ||
        has('education')) {
      return 'categoryNonFiction';
    }
    return 'categoryGeneral';
  }

  factory Book.empty() => const Book(
    id: 'empty',
    title: 'Book not found',
    authors: [],
    description: 'No book was passed to this screen.',
    thumbnail: '',
    pageCount: 0,
    publishedDate: '',
    categories: [],
    language: '',
    publisher: '',
    isbn10: '',
    isbn13: '',
    previewLink: '',
    infoLink: '',
    webReaderLink: '',
    epubDownloadLink: '',
    pdfDownloadLink: '',
    source: 'local',
  );

  factory Book.fromGoogle(Map<String, dynamic> json) {
    final volume = Map<String, dynamic>.from(
      json['volumeInfo'] as Map? ?? const {},
    );
    final access = Map<String, dynamic>.from(
      json['accessInfo'] as Map? ?? const {},
    );
    final images = Map<String, dynamic>.from(
      volume['imageLinks'] as Map? ?? const {},
    );
    final pdfAccess = Map<String, dynamic>.from(
      access['pdf'] as Map? ?? const {},
    );
    final epubAccess = Map<String, dynamic>.from(
      access['epub'] as Map? ?? const {},
    );
    final industry = (volume['industryIdentifiers'] as List? ?? const [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    String identifier(String type) {
      for (final item in industry) {
        if (item['type'] == type) return '${item['identifier'] ?? ''}';
      }
      return '';
    }

    final fallbackId = identifier('ISBN_13').isNotEmpty
        ? identifier('ISBN_13')
        : identifier('ISBN_10').isNotEmpty
        ? identifier('ISBN_10')
        : '${volume['title'] ?? 'google_book'}';

    return Book(
      id: '${json['id'] ?? fallbackId}',
      title: '${volume['title'] ?? 'Untitled'}',
      authors: (volume['authors'] as List? ?? const [])
          .map((e) => '$e')
          .toList(),
      description: _cleanDescription('${volume['description'] ?? ''}'),
      thumbnail: '${images['thumbnail'] ?? images['smallThumbnail'] ?? ''}'
          .replaceFirst('http://', 'https://'),
      pageCount: _asInt(volume['pageCount']),
      publishedDate: '${volume['publishedDate'] ?? ''}',
      categories: (volume['categories'] as List? ?? const [])
          .map((e) => '$e')
          .toList(),
      language: '${volume['language'] ?? ''}',
      publisher: '${volume['publisher'] ?? ''}',
      isbn10: identifier('ISBN_10'),
      isbn13: identifier('ISBN_13'),
      previewLink: '${volume['previewLink'] ?? ''}',
      infoLink: '${volume['infoLink'] ?? ''}',
      webReaderLink: '${access['webReaderLink'] ?? ''}',
      epubDownloadLink: '${epubAccess['downloadLink'] ?? ''}'.trim(),
      pdfDownloadLink: '${pdfAccess['downloadLink'] ?? ''}'.trim(),
      source: 'google_books',
    );
  }

  factory Book.fromOpenLibraryDoc(Map<String, dynamic> doc) {
    final isbnList = (doc['isbn'] as List? ?? const [])
        .map((e) => '$e')
        .toList();
    final coverId = doc['cover_i'];
    final key =
        '${doc['key'] ?? isbnList.firstOrNull ?? doc['title'] ?? 'open_library'}';
    final cover = coverId == null
        ? ''
        : 'https://covers.openlibrary.org/b/id/$coverId-L.jpg';
    return Book(
      id: key,
      title: '${doc['title'] ?? 'Untitled'}',
      authors: (doc['author_name'] as List? ?? const [])
          .map((e) => '$e')
          .toList(),
      description: '',
      thumbnail: cover,
      pageCount: _asInt(doc['number_of_pages_median']),
      publishedDate: '${doc['first_publish_year'] ?? ''}',
      categories: (doc['subject'] as List? ?? const [])
          .take(4)
          .map((e) => '$e')
          .toList(),
      language: (doc['language'] as List? ?? const [])
          .map((e) => '$e')
          .join(','),
      publisher: (doc['publisher'] as List? ?? const [])
          .map((e) => '$e')
          .take(1)
          .join(','),
      isbn10: isbnList.firstWhere((e) => e.length == 10, orElse: () => ''),
      isbn13: isbnList.firstWhere((e) => e.length == 13, orElse: () => ''),
      previewLink: 'https://openlibrary.org$key',
      infoLink: 'https://openlibrary.org$key',
      webReaderLink: '',
      epubDownloadLink: '',
      pdfDownloadLink: '',
      source: 'open_library',
    );
  }

  factory Book.fromGutendex(Map<String, dynamic> json) {
    final formats = Map<String, dynamic>.from(
      json['formats'] as Map? ?? const {},
    );
    String pick(String contains) {
      for (final entry in formats.entries) {
        if (entry.key.contains(contains)) return '${entry.value}';
      }
      return '';
    }

    final cover = formats['image/jpeg'] == null
        ? ''
        : '${formats['image/jpeg']}';
    return Book(
      id: 'gutendex_${json['id']}',
      title: '${json['title'] ?? 'Untitled'}',
      authors: (json['authors'] as List? ?? const [])
          .whereType<Map>()
          .map((a) => '${a['name'] ?? ''}')
          .where((name) => name.isNotEmpty)
          .toList(),
      description: 'Public-domain book from Project Gutenberg via Gutendex.',
      thumbnail: cover,
      pageCount: 0,
      publishedDate: '',
      categories: (json['subjects'] as List? ?? const [])
          .take(4)
          .map((e) => '$e')
          .toList(),
      language: (json['languages'] as List? ?? const [])
          .map((e) => '$e')
          .join(','),
      publisher: 'Project Gutenberg',
      isbn10: '',
      isbn13: '',
      previewLink: pick('text/html'),
      infoLink: 'https://www.gutenberg.org/ebooks/${json['id']}',
      webReaderLink: pick('text/html'),
      epubDownloadLink: pick('application/epub+zip'),
      pdfDownloadLink: pick('application/pdf'),
      source: 'gutendex',
    );
  }

  factory Book.fromDBooks(Map<String, dynamic> json) {
    final id = '${json['id'] ?? json['isbn13'] ?? json['title'] ?? 'dbooks'}';
    final title = '${json['title'] ?? 'Untitled'}';
    final subtitle = '${json['subtitle'] ?? ''}'.trim();
    final authorValue = json['authors'];
    final authors = authorValue is List
        ? authorValue
            .map((e) => e is Map ? '${e['name'] ?? ''}' : '$e')
            .where((name) => name.trim().isNotEmpty)
            .toList()
        : '$authorValue'
            .split(RegExp(r',|;| and '))
            .map((name) => name.trim())
            .where((name) => name.isNotEmpty && name != 'null')
            .toList();

    final downloadLink = '${json['download'] ?? ''}'.trim();
    final epubLink = '${json['epub'] ?? json['epub_url'] ?? ''}'.trim();
    final pdfLink = '${json['pdf'] ?? json['pdf_url'] ?? downloadLink}'.trim();
    final description = _cleanDescription(
      '${json['description'] ?? json['synopsis'] ?? subtitle}',
    );

    final categoriesValue = json['categories'];
    final categories = categoriesValue is List
        ? categoriesValue.map((e) => '$e').toList()
        : categoriesValue is String && categoriesValue.trim().isNotEmpty
        ? [categoriesValue]
        : const ['Free ebook'];

    return Book(
      id: id,
      title: title,
      authors: authors,
      description: description,
      thumbnail: '${json['cover_url'] ?? json['image'] ?? ''}',
      pageCount: _asInt(json['pages'] ?? json['page_count']),
      publishedDate:
          '${json['publish_date'] ?? json['publication_date'] ?? json['year'] ?? ''}',
      categories: categories,
      language: '${json['language'] ?? 'en'}',
      publisher: '${json['publisher'] ?? ''}',
      isbn10: '${json['isbn10'] ?? ''}',
      isbn13: '${json['isbn13'] ?? json['isbn'] ?? id}',
      previewLink: '${json['url'] ?? json['book_url'] ?? ''}',
      infoLink: '${json['url'] ?? json['book_url'] ?? ''}',
      webReaderLink: '',
      epubDownloadLink: epubLink,
      pdfDownloadLink: pdfLink,
      source: 'dbooks',
    );
  }

  factory Book.fromArchiveOrg(Map<String, dynamic> data, String identifier) {
    final meta = Map<String, dynamic>.from(
      data['metadata'] as Map? ?? const {},
    );
    final files = (data['files'] as List? ?? const [])
        .whereType<Map>()
        .toList();

    String? epubFile;
    String? pdfFile;
    for (final file in files) {
      final name = '${file['name'] ?? ''}';
      final format = '${file['format'] ?? ''}'.toUpperCase();
      if (name.isEmpty) continue;
      if (epubFile == null &&
          (format == 'EPUB' || name.toLowerCase().endsWith('.epub'))) {
        epubFile = name;
      }
      if (pdfFile == null &&
          (format.contains('PDF') ||
              name.toLowerCase().endsWith('.pdf') ||
              name.toLowerCase().endsWith('.lcpdf'))) {
        pdfFile = name;
      }
    }

    String firstString(dynamic value) {
      if (value is String) return value;
      if (value is List && value.isNotEmpty) return '${value.first}';
      return '';
    }

    List<String> stringList(dynamic value) {
      if (value is List) {
        return value.map((e) => '$e').where((s) => s.isNotEmpty).toList();
      }
      if (value is String && value.isNotEmpty) return [value];
      return const [];
    }

    final isbnList = stringList(meta['isbn']);
    final isbn10 = isbnList.firstWhere(
      (e) => e.replaceAll(RegExp(r'[^0-9Xx]'), '').length == 10,
      orElse: () => '',
    );
    final isbn13 = isbnList.firstWhere(
      (e) => e.replaceAll(RegExp(r'[^0-9Xx]'), '').length == 13,
      orElse: () => '',
    );

    final creator = firstString(meta['creator']);
    final authors = creator.isNotEmpty
        ? creator.split(RegExp(r'[;,]')).map((s) => s.trim()).where((s) => s.isNotEmpty).toList()
        : const <String>[];

    return Book(
      id: 'archive_org_$identifier',
      title: firstString(meta['title']).isNotEmpty
          ? firstString(meta['title'])
          : identifier,
      authors: authors,
      description: firstString(meta['description']),
      thumbnail: 'https://archive.org/services/img/$identifier',
      pageCount: _asInt(meta['pages'] ?? meta['bookpages']),
      publishedDate: firstString(meta['date']),
      categories: stringList(meta['subject']).take(6).toList(),
      language: firstString(meta['language']),
      publisher: firstString(meta['publisher']),
      isbn10: isbn10,
      isbn13: isbn13,
      previewLink: 'https://archive.org/details/$identifier',
      infoLink: 'https://archive.org/details/$identifier',
      webReaderLink: 'https://archive.org/stream/$identifier',
      epubDownloadLink: epubFile != null
          ? 'https://archive.org/download/$identifier/$epubFile'
          : '',
      pdfDownloadLink: pdfFile != null
          ? 'https://archive.org/download/$identifier/$pdfFile'
          : '',
      source: 'archive_org',
    );
  }

  factory Book.fromMap(Map<String, dynamic> map) => Book(
    id: '${map['id'] ?? ''}',
    title: '${map['title'] ?? ''}',
    authors: (map['authors'] as List? ?? const []).map((e) => '$e').toList(),
    description: '${map['description'] ?? ''}',
    thumbnail: '${map['thumbnail'] ?? ''}',
    pageCount: _asInt(map['pageCount']),
    publishedDate: '${map['publishedDate'] ?? ''}',
    categories: (map['categories'] as List? ?? const [])
        .map((e) => '$e')
        .toList(),
    language: '${map['language'] ?? ''}',
    publisher: '${map['publisher'] ?? ''}',
    isbn10: '${map['isbn10'] ?? ''}',
    isbn13: '${map['isbn13'] ?? ''}',
    previewLink: '${map['previewLink'] ?? ''}',
    infoLink: '${map['infoLink'] ?? ''}',
    webReaderLink: '${map['webReaderLink'] ?? ''}',
    epubDownloadLink: '${map['epubDownloadLink'] ?? ''}',
    pdfDownloadLink: '${map['pdfDownloadLink'] ?? ''}',
    source: '${map['source'] ?? 'local'}',
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'authors': authors,
    'description': description,
    'thumbnail': thumbnail,
    'pageCount': pageCount,
    'publishedDate': publishedDate,
    'categories': categories,
    'language': language,
    'publisher': publisher,
    'isbn10': isbn10,
    'isbn13': isbn13,
    'previewLink': previewLink,
    'infoLink': infoLink,
    'webReaderLink': webReaderLink,
    'epubDownloadLink': epubDownloadLink,
    'pdfDownloadLink': pdfDownloadLink,
    'source': source,
  };

  Book copyWith({
    String? id,
    String? title,
    List<String>? authors,
    String? description,
    String? thumbnail,
    int? pageCount,
    String? publishedDate,
    List<String>? categories,
    String? language,
    String? publisher,
    String? isbn10,
    String? isbn13,
    String? previewLink,
    String? infoLink,
    String? webReaderLink,
    String? epubDownloadLink,
    String? pdfDownloadLink,
    String? source,
  }) {
    return Book(
      id: id ?? this.id,
      title: title ?? this.title,
      authors: authors ?? this.authors,
      description: description ?? this.description,
      thumbnail: thumbnail ?? this.thumbnail,
      pageCount: pageCount ?? this.pageCount,
      publishedDate: publishedDate ?? this.publishedDate,
      categories: categories ?? this.categories,
      language: language ?? this.language,
      publisher: publisher ?? this.publisher,
      isbn10: isbn10 ?? this.isbn10,
      isbn13: isbn13 ?? this.isbn13,
      previewLink: previewLink ?? this.previewLink,
      infoLink: infoLink ?? this.infoLink,
      webReaderLink: webReaderLink ?? this.webReaderLink,
      epubDownloadLink: epubDownloadLink ?? this.epubDownloadLink,
      pdfDownloadLink: pdfDownloadLink ?? this.pdfDownloadLink,
      source: source ?? this.source,
    );
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }

  static String _cleanDescription(String value) {
    return value
        .replaceAll(RegExp('<[^>]*>'), ' ')
        .replaceAll('&quot;', '"')
        .replaceAll('&amp;', '&')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}

extension _FirstOrNull<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
