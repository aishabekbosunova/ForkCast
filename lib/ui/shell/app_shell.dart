import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../shopping/shopping_notifier.dart';

/// The frame around the four tabs.
///
/// Back button rules (documentation section 3): inside a tab, Back closes the
/// top screen of that tab (handled by the tab's own navigator). At the root
/// of any tab other than Home, Back switches to Home. At the root of Home the
/// app closes.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _selectTab(int index) {
    // Tapping the current tab again returns to its first screen.
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unbought = ref.watch(uncheckedCountProvider).value ?? 0;
    final onHome = navigationShell.currentIndex == 0;
    return PopScope(
      canPop: onHome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _selectTab(0);
      },
      child: Scaffold(
        body: navigationShell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _selectTab,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            const NavigationDestination(
              icon: Icon(Icons.search),
              label: 'Search',
            ),
            const NavigationDestination(
              icon: Icon(Icons.favorite_outline),
              selectedIcon: Icon(Icons.favorite),
              label: 'Favorites',
            ),
            // The badge follows the database: "Add missing" on a recipe
            // updates it without any refresh.
            NavigationDestination(
              icon: Badge(
                isLabelVisible: unbought > 0,
                label: Text('$unbought'),
                child: const Icon(Icons.shopping_cart_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: unbought > 0,
                label: Text('$unbought'),
                child: const Icon(Icons.shopping_cart),
              ),
              label: 'Shopping',
              tooltip: unbought > 0 ? 'Shopping, $unbought to buy' : 'Shopping',
            ),
          ],
        ),
      ),
    );
  }
}

/// Keeps every tab's navigator alive (like `StatefulShellRoute.indexedStack`)
/// and switches off heroes and animations in the hidden tabs. Without
/// HeroMode, the same meal card visible in two tabs (say Home and Search)
/// would give two heroes with one tag when a recipe opens.
class BranchStack extends StatelessWidget {
  const BranchStack({
    super.key,
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: currentIndex,
      children: [
        for (final (index, child) in children.indexed)
          HeroMode(
            enabled: index == currentIndex,
            child: TickerMode(enabled: index == currentIndex, child: child),
          ),
      ],
    );
  }
}
