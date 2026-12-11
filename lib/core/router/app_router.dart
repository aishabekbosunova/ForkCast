import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../ui/favorites/favorites_screen.dart';
import '../../ui/home/home_screen.dart';
import '../../ui/meal_detail/meal_detail_screen.dart';
import '../../ui/meal_list/meal_list_screen.dart';
import '../../ui/review/review_form_screen.dart';
import '../../ui/search/search_screen.dart';
import '../../ui/settings/settings_screen.dart';
import '../../ui/shell/app_shell.dart';
import '../../ui/shopping/shopping_item_form_screen.dart';
import '../../ui/shopping/shopping_screen.dart';

/// All locations of the app in one place, so no screen builds a path by hand.
abstract final class Routes {
  static const home = '/home';
  static const search = '/search';
  static const favorites = '/favorites';
  static const shopping = '/shopping';
  static const settings = '/settings';
  static const newShoppingItem = '/shopping/edit';

  /// [type] is `category` or `area`.
  static String mealList(String type, String value) =>
      '/home/list/$type/${Uri.encodeComponent(value)}';

  static String meal(String id) => '/meal/$id';

  static String review(String mealId) => '/meal/$mealId/review';

  static String editShoppingItem(int id) => '/shopping/edit/$id';
}

/// The root navigator. Recipe, review and settings open above the tabs.
final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// The router is a provider, so the notification handler can navigate and
/// tests can replace it.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: Routes.home,
    routes: [
      // Four bottom tabs; each keeps its own stack (indexedStack).
      StatefulShellRoute(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        navigatorContainerBuilder: (context, navigationShell, children) =>
            BranchStack(
              currentIndex: navigationShell.currentIndex,
              children: children,
            ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (context, state) => const HomeScreen(),
                routes: [
                  GoRoute(
                    path: 'list/:type/:value',
                    builder: (context, state) => MealListScreen(
                      type: state.pathParameters['type']!,
                      value: state.pathParameters['value']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.search,
                builder: (context, state) => const SearchScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.favorites,
                builder: (context, state) => const FavoritesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.shopping,
                builder: (context, state) => const ShoppingScreen(),
                routes: [
                  // Siblings, not nested: Back from editing an item must
                  // return to the list, not to an empty "New item" form.
                  GoRoute(
                    path: 'edit',
                    builder: (context, state) => const ShoppingItemFormScreen(),
                  ),
                  GoRoute(
                    path: 'edit/:itemId',
                    builder: (context, state) => ShoppingItemFormScreen(
                      itemId: int.tryParse(state.pathParameters['itemId']!),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      // Above the tabs: reachable from any tab and from a notification.
      GoRoute(
        path: '/meal/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            MealDetailScreen(mealId: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'review',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) =>
                ReviewFormScreen(mealId: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: Routes.settings,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Opens a recipe from a notification so that Back leads to Home rather
/// than closing the app (documentation section 3): first Home, then the
/// recipe on top. The push waits for the frame that applies the `go`, so
/// it builds on the new location.
Future<void> openMealFromNotification(GoRouter router, String mealId) async {
  router.go(Routes.home);
  await SchedulerBinding.instance.endOfFrame;
  router.push(Routes.meal(mealId));
}

/// Opens each notification tap once.
///
/// On a cold start flutter_local_notifications reports the same tap twice:
/// to the tap callback and as the launch notification. The second report of
/// the same meal within a few seconds is ignored. Navigation waits for a
/// frame, because the callback can arrive before the app is on screen.
class NotificationOpener {
  NotificationOpener(this._router, {this._clock = DateTime.now});

  final GoRouter Function() _router;
  final DateTime Function() _clock;
  String? _lastMealId;
  DateTime? _lastAt;

  static const _duplicateWindow = Duration(seconds: 5);

  /// Returns false when the tap was a duplicate and nothing happens.
  bool open(String mealId) {
    final now = _clock();
    final lastAt = _lastAt;
    if (mealId == _lastMealId &&
        lastAt != null &&
        now.difference(lastAt) < _duplicateWindow) {
      return false;
    }
    _lastMealId = mealId;
    _lastAt = now;
    SchedulerBinding.instance
      ..addPostFrameCallback((_) => openMealFromNotification(_router(), mealId))
      ..ensureVisualUpdate();
    return true;
  }
}
