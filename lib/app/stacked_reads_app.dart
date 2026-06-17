import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import '../core/network/api_client.dart';
import '../core/storage/local_store.dart';
import '../features/auth/presentation/auth_provider.dart';
import '../features/books/data/repositories/book_repository.dart';
import '../features/books/data/services/dbooks_service.dart';
import '../features/books/data/services/google_books_service.dart';
import '../features/books/data/services/gutendex_service.dart';
import '../features/books/data/services/nyt_books_service.dart';
import '../features/books/data/services/open_library_service.dart';
import '../features/books/presentation/book_search_provider.dart';
import '../features/goals/data/goal_repository.dart';
import '../features/goals/presentation/goal_provider.dart';
import '../features/settings/presentation/settings_provider.dart';
import '../features/shelves/data/repositories/shelf_repository.dart';
import '../features/shelves/presentation/shelf_provider.dart';
import 'localization/app_strings.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class StackedReadsApp extends StatelessWidget {
  const StackedReadsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider(create: (_) => ApiClient()),
        Provider(create: (_) => LocalStore.instance),
        // Book Services
        Provider(
          create: (context) => GoogleBooksService(context.read<ApiClient>()),
        ),
        Provider(
          create: (context) => GutendexService(context.read<ApiClient>()),
        ),
        Provider(
          create: (context) => OpenLibraryService(context.read<ApiClient>()),
        ),
        Provider(
          create: (context) => NytBooksService(context.read<ApiClient>()),
        ),
        Provider(
          create: (context) => DBooksService(context.read<ApiClient>()),
        ),
        // Repositories
        Provider(
          create: (context) => BookRepository(
            dBooks: context.read<DBooksService>(),
            googleBooks: context.read<GoogleBooksService>(),
            gutendex: context.read<GutendexService>(),
            openLibrary: context.read<OpenLibraryService>(),
            nytBooks: context.read<NytBooksService>(),
          ),
        ),
        Provider(
          create: (context) => ShelfRepository(context.read<LocalStore>()),
        ),
        Provider(
          create: (context) => GoalRepository(context.read<LocalStore>()),
        ),
        // Providers
        ChangeNotifierProvider(create: (_) => AuthProvider()..bootstrap()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()..load()),
        ChangeNotifierProvider(
          create: (context) =>
              ShelfProvider(
                context.read<ShelfRepository>(),
                context.read<AuthProvider>(),
                context.read<BookRepository>(),
              )..load(),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              GoalProvider(
                context.read<GoalRepository>(),
                context.read<AuthProvider>(),
              )..load(),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              BookSearchProvider(context.read<BookRepository>()),
        ),
      ],
      child: Builder(
        builder: (context) {
          final themeMode = context.select((SettingsProvider s) => s.themeMode);
          final accentColor = context.select((SettingsProvider s) => s.accentColor);
          final compactUi = context.select((SettingsProvider s) => s.compactUi);
          final localeCode = context.select((SettingsProvider s) => s.localeCode);
          final readerFontSize = context.select((SettingsProvider s) => s.readerFontSize);
          final textScale = (readerFontSize / 18).clamp(0.78, 1.35).toDouble();
          return MaterialApp.router(
            debugShowCheckedModeBanner: false,
            title: 'StackedReads',
            theme: AppTheme.light(
              seedColor: accentColor,
              compactUi: compactUi,
              textScale: 1.0,
            ),
            darkTheme: AppTheme.dark(
              seedColor: accentColor,
              compactUi: compactUi,
              textScale: 1.0,
            ),
            themeMode: themeMode,
            builder: (context, child) {
              return MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(textScale)),
                child: child!,
              );
            },
            locale: Locale(localeCode),
            supportedLocales: AppStrings.supportedLocales,
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            routerConfig: AppRouter.router,
          );
        },
      ),
    );
  }
}
