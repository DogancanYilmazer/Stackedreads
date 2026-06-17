import 'dart:async';
import 'dart:io';

import 'package:epub_view/epub_view.dart' as epub;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pdfx/pdfx.dart' as pdfx;
import 'package:provider/provider.dart';

import '../../../app/localization/app_strings.dart';
import '../../../app/router/app_router.dart';
import '../../../shared/widgets/glass_panel.dart';
import '../../../shared/widgets/holo_surface.dart';
import '../../books/data/models/book.dart';
import '../../shelves/data/models/user_book.dart';
import '../../shelves/presentation/shelf_provider.dart';

Future<void> _deleteLocalFile(String path) async {
  try {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  } catch (_) {}
}

class ReaderScreen extends StatelessWidget {
  const ReaderScreen({super.key, required this.args});

  final ReaderArgs? args;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final userBook = args?.userBook;
    final book = args?.book;

    if (args == null || userBook == null || book == null) {
      return Scaffold(
        body: HoloSurface(child: GlassPanel(child: Text(s.t('reader')))),
      );
    }

    if (!userBook.hasLocalFile) {
      return Scaffold(
        body: HoloSurface(
          child: Column(
            children: [
              Row(
                children: [
                  IconButton.filledTonal(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      book.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GlassPanel(child: Text(s.t('legalOnly'))),
            ],
          ),
        ),
      );
    }

    return _ReaderFileGate(
      book: book,
      userBook: userBook,
    );
  }
}

class _ReaderFileGate extends StatefulWidget {
  const _ReaderFileGate({required this.book, required this.userBook});

  final Book book;
  final UserBook userBook;

  @override
  State<_ReaderFileGate> createState() => _ReaderFileGateState();
}

class _ReaderFileGateState extends State<_ReaderFileGate> {
  late Future<_ReaderFileInfo> _fileInfo;

  @override
  void initState() {
    super.initState();
    _fileInfo = _checkReaderFile(widget.userBook);
  }

  @override
  void didUpdateWidget(covariant _ReaderFileGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userBook.localFilePath != widget.userBook.localFilePath ||
        oldWidget.userBook.localFileType != widget.userBook.localFileType) {
      _fileInfo = _checkReaderFile(widget.userBook);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_ReaderFileInfo>(
      future: _fileInfo,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _ReaderLoading(title: widget.book.title);
        }

        if (snapshot.hasError || snapshot.data == null) {
          return _ReaderOpenError(
            title: widget.book.title,
            message: _readerErrorMessage(context, snapshot.error),
            path: widget.userBook.localFilePath,
            book: widget.book,
          );
        }

        final file = snapshot.data!;
        if (file.fileType == 'epub') {
          return _EpubReader(
            title: widget.book.title,
            path: file.path,
            book: widget.book,
            userBook: widget.userBook,
          );
        }
        if (file.fileType == 'pdf') {
          return _PdfReader(
            title: widget.book.title,
            path: file.path,
            book: widget.book,
            userBook: widget.userBook,
          );
        }

        return _ReaderOpenError(
          title: widget.book.title,
          message:
              '${AppStrings.of(context).t('unsupportedFileType')}: ${file.fileType}',
          path: file.path,
          book: widget.book,
        );
      },
    );
  }
}

class _ReaderFileInfo {
  const _ReaderFileInfo({required this.path, required this.fileType});

  final String path;
  final String fileType;
}

class _ReaderFileException implements Exception {
  const _ReaderFileException(this.key);

  final String key;
}

Future<_ReaderFileInfo> _checkReaderFile(UserBook userBook) async {
  final path = userBook.localFilePath.trim();
  if (path.isEmpty) {
    throw const _ReaderFileException('downloadMissing');
  }

  final fileType = _readerFileType(path, userBook.localFileType);
  if (fileType.isEmpty) {
    throw const _ReaderFileException('unsupportedFileType');
  }

  final file = File(path);
  if (!await file.exists()) {
    throw const _ReaderFileException('downloadMissing');
  }
  final size = await file.length();
  if (size <= 0) {
    throw const _ReaderFileException('downloadEmpty');
  }

  return _ReaderFileInfo(path: path, fileType: fileType);
}

String _readerFileType(String path, String storedType) {
  final type = storedType.trim().toLowerCase();
  if (type == 'epub' || path.toLowerCase().endsWith('.epub')) return 'epub';
  if (type == 'pdf' ||
      type == 'lcpdf' ||
      path.toLowerCase().endsWith('.pdf') ||
      path.toLowerCase().endsWith('.lcpdf')) {
    return 'pdf';
  }
  return '';
}

String _readerErrorMessage(BuildContext context, Object? error) {
  final s = AppStrings.of(context);
  if (error is _ReaderFileException) {
    return s.t(error.key);
  }
  return error?.toString() ?? s.t('readerOpenFailed');
}

class _ReaderLoading extends StatelessWidget {
  const _ReaderLoading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      body: HoloSurface(
        child: Center(
          child: GlassPanel(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox.square(
                  dimension: 36,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 6),
                Text(s.t('openingReader')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReaderOpenError extends StatelessWidget {
  const _ReaderOpenError({
    required this.title,
    required this.message,
    required this.path,
    required this.book,
  });

  final String title;
  final String message;
  final String path;
  final Book book;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      body: HoloSurface(
        child: Center(
          child: GlassPanel(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48),
                  const SizedBox(height: 16),
                  Text(
                    s.t('readerOpenFailed'),
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(message, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            Navigator.of(context).maybePop();
                          }
                        },
                        child: Text(s.t('goBack')),
                      ),
                      OutlinedButton(
                        onPressed: () async {
                          await _deleteLocalFile(path);
                          if (!context.mounted) return;
                          await context.read<ShelfProvider>().clearLocalFile(
                                book,
                              );
                          if (context.mounted) context.pop();
                        },
                        child: Text(s.t('removeDownload')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReaderInlineError extends StatelessWidget {
  const _ReaderInlineError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GlassPanel(
          child: Text(message, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}

Widget _readerLoader(BuildContext context) {
  return const Center(child: CircularProgressIndicator());
}

Widget _readerPackageErrorBuilder(BuildContext context, Exception error) {
  return _ReaderInlineError(message: error.toString());
}

class _EpubReader extends StatefulWidget {
  const _EpubReader({
    required this.title,
    required this.path,
    required this.book,
    required this.userBook,
  });

  final String title;
  final String path;
  final Book book;
  final UserBook userBook;

  @override
  State<_EpubReader> createState() => _EpubReaderState();
}

class _EpubReaderState extends State<_EpubReader> {
  epub.EpubController? _controller;
  DateTime? _lastSavedAt;
  int? _lastSyncedPage;
  Timer? _saveTimer;
  late int _currentPage;
  late int _totalPages;
  String? _error;

  int get _remainingPages =>
      (_totalPages - _currentPage).clamp(0, _totalPages).toInt();
  double get _progress =>
      _totalPages <= 0
          ? 0.0
          : (_currentPage / _totalPages).clamp(0.0, 1.0).toDouble();

  @override
  void initState() {
    super.initState();
    _totalPages = _knownTotalPages(widget.book, widget.userBook);
    _currentPage = widget.userBook.currentPage.clamp(0, _totalPages).toInt();
    _lastSyncedPage = widget.userBook.currentPage;
    _initController();
  }

  void _initController() {
    try {
      _controller = epub.EpubController(
        document: epub.EpubDocument.openFile(File(widget.path)),
      );
    } catch (e) {
      setState(() {
        _error = 'Cannot open EPUB: ${e.toString()}';
      });
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    if (_currentPage != _lastSyncedPage) {
      try {
        context.read<ShelfProvider>().updateProgress(
          widget.book,
          _currentPage,
          totalPages: _totalPages,
        );
      } catch (_) {}
    }
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _saveCurrentPage(int page) async {
    _lastSyncedPage = page;
    await context.read<ShelfProvider>().updateProgress(
      widget.book,
      page,
      totalPages: _totalPages,
    );
  }

  void _queueProgressSave(int page) {
    if (page == _lastSyncedPage) return;
    final now = DateTime.now();
    if (_lastSavedAt == null || now.difference(_lastSavedAt!).inSeconds >= 2) {
      _lastSavedAt = now;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_saveCurrentPage(page));
      });
      return;
    }
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 2), () {
      _lastSavedAt = DateTime.now();
      if (mounted) unawaited(_saveCurrentPage(page));
    });
  }

  Future<bool> _handleRoutePop() async {
    _saveTimer?.cancel();
    await _saveCurrentPage(_currentPage);
    return true;
  }

  Future<void> _closeReader() async {
    _saveTimer?.cancel();
    await _saveCurrentPage(_currentPage);
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      await Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    if (_error != null) {
      return _ReaderOpenError(
        title: widget.title,
        message: _error!,
        path: widget.path,
        book: widget.book,
      );
    }

    if (_controller == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final controller = _controller!;
    return WillPopScope(
      onWillPop: _handleRoutePop,
      child: Scaffold(
        appBar: AppBar(
          title: epub.EpubViewActualChapter(
            controller: controller,
            builder: (chapter) => Text(
              chapter?.chapter?.Title?.replaceAll('\n', ' ').trim().isNotEmpty ==
                      true
                  ? chapter!.chapter!.Title!.replaceAll('\n', ' ').trim()
                  : widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          actions: [
            _ReaderPageBadge(
              currentPage: _currentPage,
              totalPages: _totalPages,
            ),
            IconButton(
              tooltip: s.t('closeReader'),
              onPressed: _closeReader,
              icon: const Icon(Icons.close_rounded),
            ),
          ],
          bottom: _ReaderProgressBar(
            currentPage: _currentPage,
            totalPages: _totalPages,
            remainingPages: _remainingPages,
            progress: _progress,
            categoryLabel: s.t(widget.book.categoryLabelKey),
            currentLabel: s.t('currentPage'),
            remainingLabel: s.t('remainingPages'),
            pageOfLabel: s.t('pageOf'),
          ),
        ),
        drawer: Drawer(
          child: SafeArea(
            child: epub.EpubViewTableOfContents(controller: controller),
          ),
        ),
        body: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            final max = n.metrics.maxScrollExtent <= 0
                ? 1.0
                : n.metrics.maxScrollExtent;
            final fraction = (n.metrics.pixels / max).clamp(0.0, 1.0);
            final page = (fraction * _totalPages)
                .round()
                .clamp(0, _totalPages)
                .toInt();
            if (page != _currentPage) {
              setState(() => _currentPage = page);
            }
            _queueProgressSave(page);
            return false;
          },
          child: epub.EpubView(
            controller: controller,
            onDocumentError: (error) {
              if (!mounted) return;
              setState(() {
                _error = 'Cannot open EPUB: ${error ?? 'Unknown error'}';
              });
            },
            builders: epub.EpubViewBuilders<epub.DefaultBuilderOptions>(
              options: const epub.DefaultBuilderOptions(),
              loaderBuilder: _readerLoader,
              errorBuilder: _readerPackageErrorBuilder,
            ),
          ),
        ),
      ),
    );
  }
}

class _PdfReader extends StatefulWidget {
  const _PdfReader({
    required this.title,
    required this.path,
    required this.book,
    required this.userBook,
  });

  final String title;
  final String path;
  final Book book;
  final UserBook userBook;

  @override
  State<_PdfReader> createState() => _PdfReaderState();
}

class _PdfReaderState extends State<_PdfReader> {
  pdfx.PdfControllerPinch? _pinchController;
  pdfx.PdfController? _simpleController;
  DateTime? _lastSavedAt;
  int? _lastSyncedPage;
  Timer? _saveTimer;
  bool _ignoreInitialViewPageChange = false;
  late int _currentPage;
  late int _totalPages;
  String? _error;

  int get _remainingPages =>
      (_totalPages - _currentPage).clamp(0, _totalPages).toInt();
  double get _progress =>
      _totalPages <= 0
          ? 0.0
          : (_currentPage / _totalPages).clamp(0.0, 1.0).toDouble();
  int get _initialViewPage => widget.userBook.currentPage <= 0
      ? 1
      : widget.userBook.currentPage.clamp(1, _totalPages).toInt();
  int get _controllerPage =>
      _pinchController?.pageListenable.value ??
      _simpleController?.pageListenable.value ??
      _currentPage;
  bool get _useSimplePdfView => Platform.isWindows;

  @override
  void initState() {
    super.initState();
    _totalPages = _knownTotalPages(widget.book, widget.userBook);
    _currentPage = widget.userBook.currentPage.clamp(0, _totalPages).toInt();
    _lastSyncedPage = _currentPage;
    _ignoreInitialViewPageChange = widget.userBook.currentPage <= 0;
    _initController();
  }

  void _initController() {
    try {
      final document = pdfx.PdfDocument.openFile(widget.path);
      if (_useSimplePdfView) {
        _simpleController = pdfx.PdfController(
          document: document,
          initialPage: _initialViewPage,
        );
        _simpleController?.pageListenable.addListener(_handlePageChanged);
        return;
      }

      _pinchController = pdfx.PdfControllerPinch(
        document: document,
        initialPage: _initialViewPage,
      );
      _pinchController?.pageListenable.addListener(_handlePageChanged);
    } catch (e) {
      _error = 'Cannot open PDF: $e';
    }
  }

  void _handlePageChanged() {
    _handlePageChangedFromView(_controllerPage);
  }

  void _handlePageChangedFromView(int page) {
    final normalizedPage = page.clamp(0, _totalPages).toInt();
    if (!mounted) return;
    if (_ignoreInitialViewPageChange && normalizedPage <= 1) {
      _ignoreInitialViewPageChange = false;
      return;
    }
    _ignoreInitialViewPageChange = false;
    if (normalizedPage != _currentPage) {
      setState(() => _currentPage = normalizedPage);
    }
    _queueProgressSave(normalizedPage);
  }

  void _handleDocumentLoaded(pdfx.PdfDocument document) {
    final pageCount = document.pagesCount;
    if (pageCount <= 0 || pageCount == _totalPages || !mounted) return;
    final normalizedPage = _currentPage <= 0
        ? 0
        : _currentPage.clamp(1, pageCount).toInt();
    setState(() {
      _totalPages = pageCount;
      _currentPage = normalizedPage;
    });
  }

  void _handleDocumentError(Object error) {
    if (!mounted) return;
    setState(() {
      _error = 'Cannot open PDF: $error';
    });
  }

  void _queueProgressSave(int page) {
    if (page == _lastSyncedPage) return;
    final now = DateTime.now();
    if (_lastSavedAt == null || now.difference(_lastSavedAt!).inSeconds >= 2) {
      _lastSavedAt = now;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_saveCurrentPage(page));
      });
      return;
    }
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 2), () {
      _lastSavedAt = DateTime.now();
      if (mounted) unawaited(_saveCurrentPage(page));
    });
  }

  Future<void> _saveCurrentPage(int page) async {
    _lastSyncedPage = page;
    await context.read<ShelfProvider>().updateProgress(
      widget.book,
      page,
      totalPages: _totalPages,
    );
  }

  Future<bool> _handleRoutePop() async {
    _saveTimer?.cancel();
    await _saveCurrentPage(_currentPage);
    return true;
  }

  Future<void> _closeReader() async {
    _saveTimer?.cancel();
    await _saveCurrentPage(_currentPage);
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      await Navigator.of(context).maybePop();
    }
  }

  @override
  void dispose() {
    _pinchController?.pageListenable.removeListener(_handlePageChanged);
    _simpleController?.pageListenable.removeListener(_handlePageChanged);
    _saveTimer?.cancel();
    if (_currentPage != _lastSyncedPage) {
      try {
        context.read<ShelfProvider>().updateProgress(
          widget.book,
          _currentPage,
          totalPages: _totalPages,
        );
      } catch (_) {}
    }
    _pinchController?.dispose();
    _simpleController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    if (_error != null) {
      return _ReaderOpenError(
        title: widget.title,
        message: _error!,
        path: widget.path,
        book: widget.book,
      );
    }

    return WillPopScope(
      onWillPop: _handleRoutePop,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          actions: [
            _ReaderPageBadge(
              currentPage: _currentPage,
              totalPages: _totalPages,
            ),
            IconButton(
              tooltip: s.t('closeReader'),
              onPressed: _closeReader,
              icon: const Icon(Icons.close_rounded),
            ),
          ],
          bottom: _ReaderProgressBar(
            currentPage: _currentPage,
            totalPages: _totalPages,
            remainingPages: _remainingPages,
            progress: _progress,
            categoryLabel: s.t(widget.book.categoryLabelKey),
            currentLabel: s.t('currentPage'),
            remainingLabel: s.t('remainingPages'),
            pageOfLabel: s.t('pageOf'),
          ),
        ),
        body: _buildPdfView(),
      ),
    );
  }

  Widget _buildPdfView() {
    final simpleController = _simpleController;
    if (simpleController != null) {
      return pdfx.PdfView(
        controller: simpleController,
        onDocumentLoaded: _handleDocumentLoaded,
        onDocumentError: _handleDocumentError,
        onPageChanged: _handlePageChangedFromView,
        builders: pdfx.PdfViewBuilders<pdfx.DefaultBuilderOptions>(
          options: const pdfx.DefaultBuilderOptions(),
          documentLoaderBuilder: _readerLoader,
          pageLoaderBuilder: _readerLoader,
          errorBuilder: _readerPackageErrorBuilder,
        ),
      );
    }

    final pinchController = _pinchController;
    if (pinchController == null) {
      return _readerLoader(context);
    }

    return pdfx.PdfViewPinch(
      controller: pinchController,
      onDocumentLoaded: _handleDocumentLoaded,
      onDocumentError: _handleDocumentError,
      onPageChanged: _handlePageChangedFromView,
      builders: pdfx.PdfViewPinchBuilders<pdfx.DefaultBuilderOptions>(
        options: const pdfx.DefaultBuilderOptions(),
        documentLoaderBuilder: _readerLoader,
        pageLoaderBuilder: _readerLoader,
        errorBuilder: _readerPackageErrorBuilder,
      ),
    );
  }
}

class _ReaderProgressBar extends StatelessWidget
    implements PreferredSizeWidget {
  const _ReaderProgressBar({
    required this.currentPage,
    required this.totalPages,
    required this.remainingPages,
    required this.progress,
    required this.categoryLabel,
    required this.currentLabel,
    required this.remainingLabel,
    required this.pageOfLabel,
  });

  final int currentPage;
  final int totalPages;
  final int remainingPages;
  final double progress;
  final String categoryLabel;
  final String currentLabel;
  final String remainingLabel;
  final String pageOfLabel;

  @override
  Size get preferredSize => const Size.fromHeight(78);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final accent = theme.colorScheme.primary;
    final displayPage = _displayPage(currentPage, totalPages);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              color: accent,
              backgroundColor: accent.withAlpha((.12 * 255).round()),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _ReaderMetric(
                  label: currentLabel,
                  value: '$displayPage $pageOfLabel $totalPages',
                  mutedColor: muted,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ReaderMetric(
                  label: remainingLabel,
                  value: '$remainingPages',
                  mutedColor: muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Chip(
              label: Text(categoryLabel),
              side: BorderSide(color: accent.withAlpha((.18 * 255).round())),
              backgroundColor: accent.withAlpha((.08 * 255).round()),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReaderPageBadge extends StatelessWidget {
  const _ReaderPageBadge({required this.currentPage, required this.totalPages});

  final int currentPage;
  final int totalPages;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayPage = _displayPage(currentPage, totalPages);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text(
            '$displayPage/$totalPages',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

class _ReaderMetric extends StatelessWidget {
  const _ReaderMetric({
    required this.label,
    required this.value,
    required this.mutedColor,
  });

  final String label;
  final String value;
  final Color mutedColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: mutedColor,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
        ),
      ],
    );
  }
}


int _knownTotalPages(Book book, UserBook userBook) {
  var total = book.effectivePageCount;
  if (userBook.totalPages > total) total = userBook.totalPages;
  if (userBook.currentPage > total) total = userBook.currentPage;
  return total <= 0 ? 1 : total;
}

int _displayPage(int currentPage, int totalPages) {
  if (totalPages <= 0) return currentPage < 0 ? 0 : currentPage;
  return currentPage.clamp(0, totalPages).toInt();
}
