import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/login_screen.dart';
import '../../features/books/data/models/book.dart';
import '../../features/books/presentation/book_detail_screen.dart';
import '../../features/books/presentation/isbn_scanner_screen.dart';
import '../../features/books/presentation/search_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/reader/presentation/reader_screen.dart';
import '../../features/shelves/data/models/user_book.dart';
import '../../features/shelves/presentation/shelves_screen.dart';
import '../../features/stats/presentation/stats_screen.dart';
import 'app_shell.dart';

class ReaderArgs {
  const ReaderArgs({required this.book, required this.userBook});
  final Book book;
  final UserBook userBook;
}

class AppRouter {
  const AppRouter._();

  static final router = GoRouter(
    initialLocation: '/login',
    routes: [
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => _fade(const LoginScreen()),
      ),
      GoRoute(
        path: '/home',
        pageBuilder: (context, state) =>
            _fade(const AppShell(child: HomeScreen())),
      ),
      GoRoute(
        path: '/search',
        pageBuilder: (context, state) =>
            _fade(const AppShell(child: SearchScreen())),
      ),
      GoRoute(
        path: '/scanner',
        pageBuilder: (context, state) => _fade(const IsbnScannerScreen()),
      ),
      GoRoute(
        path: '/shelves',
        pageBuilder: (context, state) =>
            _fade(const AppShell(child: ShelvesScreen())),
      ),
      GoRoute(
        path: '/stats',
        pageBuilder: (context, state) =>
            _fade(const AppShell(child: StatsScreen())),
      ),
      GoRoute(
        path: '/profile',
        pageBuilder: (context, state) =>
            _fade(const AppShell(child: ProfileScreen())),
      ),
      GoRoute(
        path: '/book',
        pageBuilder: (context, state) {
          final book = state.extra as Book?;
          return _fade(BookDetailScreen(book: book));
        },
      ),
      GoRoute(
        path: '/reader',
        pageBuilder: (context, state) {
          final args = state.extra as ReaderArgs?;
          return _fade(ReaderScreen(args: args));
        },
      ),
    ],
  );

  static CustomTransitionPage<void> _fade(Widget child) {
    return CustomTransitionPage<void>(
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          ),
          child: child,
        );
      },
    );
  }
}
