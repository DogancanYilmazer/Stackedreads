import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../localization/app_strings.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final location = GoRouterState.of(context).uri.path;
    final index = _indexFor(location);

    return Scaffold(
      extendBody: true,
      body: child,
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Theme.of(
                context,
              ).colorScheme.outlineVariant.withAlpha((.72 * 255).round()),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: NavigationBar(
              selectedIndex: index,
              onDestinationSelected: (value) {
                switch (value) {
                  case 0:
                    context.go('/home');
                    break;
                  case 1:
                    context.go('/search');
                    break;
                  case 2:
                    context.go('/shelves');
                    break;
                  case 3:
                    context.go('/stats');
                    break;
                  case 4:
                    context.go('/profile');
                    break;
                }
              },
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home),
                  label: s.t('home'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.search),
                  label: s.t('search'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.library_books_outlined),
                  selectedIcon: const Icon(Icons.library_books),
                  label: s.t('shelves'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.bar_chart_outlined),
                  selectedIcon: const Icon(Icons.bar_chart),
                  label: s.t('stats'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.person_outline),
                  selectedIcon: const Icon(Icons.person),
                  label: s.t('profile'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  int _indexFor(String location) {
    if (location.startsWith('/search')) return 1;
    if (location.startsWith('/shelves')) return 2;
    if (location.startsWith('/stats')) return 3;
    if (location.startsWith('/profile')) return 4;
    return 0;
  }
}
