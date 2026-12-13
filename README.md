# Forkcast

Forkcast is an Android app that helps you decide what to cook and carries that decision
through to a shopping list. The name blends *fork* and *forecast*: every day the app gives
a "forecast", the meal of the day, and sends a notification that opens the recipe.

Recipes come from the public [TheMealDB](https://www.themealdb.com) REST API. Favorites,
reviews and the shopping list are stored locally in a drift database, so the main screens
also work in airplane mode.

**Core flow:** a "Meal of the day" notification opens the recipe → tick the ingredients you
already have → add the rest to the shopping list with one button → check items off in the
store, offline → after cooking, leave a review (rating, note, date).

## Track

**Flutter (Dart).** It is the stack used in the course labs and code reviews, and the one the
developer has commercial experience with. Android only: application id `com.forkcast.app`,
minimum Android 7.0 (API 24).

## Screenshots

| | Home | Recipe | Shopping list |
|---|---|---|---|
| Light | <img src="screenshots/home_light.png" width="220" alt="Home, light theme"> | <img src="screenshots/recipe_light.png" width="220" alt="Recipe, light theme"> | <img src="screenshots/shopping_light.png" width="220" alt="Shopping list, light theme"> |
| Dark | <img src="screenshots/home_dark.png" width="220" alt="Home, dark theme"> | <img src="screenshots/recipe_dark.png" width="220" alt="Recipe, dark theme"> | <img src="screenshots/shopping_dark.png" width="220" alt="Shopping list, dark theme"> |

Taken on the Pixel 7 emulator (Android 15).

## Features

- **Home:** meal of the day, world cuisines, categories; pull to refresh.
- **Meal lists** for a category or cuisine, and **search** by name (400 ms debounce) or by one ingredient.
- **Adaptive layout:** on screens wider than 600 dp (a phone in landscape, a tablet) a meal list
  and the chosen recipe are shown side by side.
- **Recipe:** photo, ingredients with "I have it" checkboxes, instructions, favorite button,
  "Add missing to shopping list".
- **Favorites** with "Want to try" / "Cooked" filters, swipe to remove with Undo.
- **Review form:** rating, date cooked (no future dates), note up to 500 characters.
- **Shopping list** grouped by recipe, with a form to add and edit items, strike-through for
  bought items and a badge with the number left to buy.
- **Settings:** theme (system, light, dark), meal of the day on/off, Wi-Fi only, "Refresh meal
  of the day now", last update time.
- **Background task:** WorkManager fetches the meal of the day once a day, saves it and shows a
  notification (Android 13+ permission requested). Tapping the notification opens the recipe,
  with Home behind it.

## Setup

Flutter **3.47.9** (stable, Dart 3.13.7) and the Android SDK.

```bash
flutter pub get
# only after changing DTOs, drift tables or the retrofit interface:
dart run build_runner build --delete-conflicting-outputs
flutter run
```

Generated files (`*.g.dart`) and `pubspec.lock` are committed, so a fresh clone runs without
the build_runner step.

### Release build

Release builds are signed with the key named in `android/key.properties`:

```properties
storePassword=...
keyPassword=...
keyAlias=forkcast
storeFile=C:/path/to/forkcast-release.jks
```

`key.properties` and `*.jks` are git-ignored and never committed. Without the file (for
example in a fresh clone) the release build falls back to the debug key, so it still builds.

```bash
flutter build apk --release
# build/app/outputs/flutter-apk/app-release.apk
```

## API

[TheMealDB](https://www.themealdb.com/api.php), base URL
`https://www.themealdb.com/api/json/v1/1/`. The `1` in the URL is TheMealDB's **public test
key**, published in its documentation for development and education. It is not a secret, so
no private key is stored in the repository.

| Endpoint | Used for |
|---|---|
| `random.php` | Meal of the day (background task and Home) |
| `categories.php` | Categories on Home |
| `list.php?a=list` | Cuisines on Home |
| `list.php?i=list` | Ingredient list for search by ingredient |
| `filter.php?c=` / `filter.php?a=` | Meals of a category / cuisine |
| `filter.php?i=` | Search by ingredient |
| `search.php?s=` | Search by name |
| `lookup.php?i=` | Full recipe |

The API answers `"meals": null` when nothing is found and sends ingredients as fields
`strIngredient1`…`strIngredient20`; both are handled in `MealDto` and `MealRepository`.

## Architecture

```mermaid
flowchart LR
    UI["UI screens<br/>render state only"] -- events --> SH["State holders<br/>Notifier / AsyncNotifier"]
    SH -- calls --> R["Repositories<br/>single source of truth"]
    R --> API["MealApi<br/>retrofit + dio"]
    R --> DB["AppDatabase<br/>drift"]
    R --> P["SettingsStorage<br/>shared_preferences"]
    BG["Background task<br/>own isolate"] -- same repository code --> R
    BG --> N["Notification"]
    DB -. "watch() streams" .-> SH
```

- **UI** (`lib/ui/`) only renders state. Screen files import no `dio`, `drift`,
  `shared_preferences` or `data/` code, and use colours only from the theme.
- **State holders:** one Riverpod `Notifier` / `AsyncNotifier` per screen, next to the screen file.
- **Repositories** (`lib/data/repositories/`) decide where data comes from, map DTOs and rows to
  domain models and turn network errors into a sealed `AppFailure`.
- **DI:** every dependency is a provider in `lib/di/providers.dart`; tests override them with fakes.
- **Offline first:** lists and recipes are read from drift; a refresh fetches from the API and
  writes to the database, which updates the screen through `watch()` streams.
- **Background:** the WorkManager task runs in its own isolate with its own database and API
  objects, but the same `MealRepository` class.

```
lib/
  core/        theme, router, errors, extensions, shared widgets
  domain/      models
  data/        api (retrofit + DTOs), db (drift tables, DAOs, migrations), prefs, repositories
  di/          providers
  ui/          one folder per screen: screen + state holder
  background/  callback dispatcher, daily meal task, notification service, scheduler
```

## Requirements

| # | Requirement | How it is met | Where in code |
|---|---|---|---|
| 1 | 4+ screens: list, detail, form | 9 screens on 10 routes; the review and shopping item forms create and edit data | `lib/core/router/app_router.dart`, `lib/ui/meal_list/meal_list_screen.dart`, `lib/ui/meal_detail/meal_detail_screen.dart`, `lib/ui/shopping/shopping_item_form_screen.dart`, `lib/ui/review/review_form_screen.dart` |
| 2 | Lazy list / grid with real data | Lazy grids for categories and meals, lazy lists for favorites, shopping and search; images via `cached_network_image` with placeholder and error | `lib/ui/home/home_screen.dart`, `lib/ui/meal_list/meal_list_screen.dart`, `lib/core/widgets/meal_image.dart` |
| 3 | Material 3, custom scheme, light and dark | `ColorScheme.fromSeed` for both themes; colours only via `context.colors` | `lib/core/theme/app_theme.dart`, `lib/core/extensions/context_extensions.dart` |
| 4 | Animation | `Hero` (photo from card to recipe), `AnimatedContainer` (ingredient and shopping rows), `AnimationController` + `ScaleTransition` (favorite heart) | `lib/ui/meal_detail/meal_detail_screen.dart`, `lib/ui/meal_detail/favorite_button.dart`, `lib/ui/shopping/shopping_screen.dart` |
| 5 | Accessibility | Semantics labels, tooltips, 48 dp tap targets, contrast and 2x font checked by tests | `lib/core/widgets/meal_image.dart`, `lib/ui/meal_detail/favorite_button.dart`, `lib/ui/review/rating_input.dart`, `test/widget/accessibility_test.dart` |
| 6 | Lifecycle: rotation and background | State lives in providers; `AppLifecycleListener` forwards events to `AppLifecycleNotifier`, which refreshes after 30 minutes away or on a new day | `lib/app.dart`, `lib/ui/shell/app_lifecycle_notifier.dart` |
| 7 | State holder, no logic in UI | A `Notifier` / `AsyncNotifier` per screen | `lib/ui/home/home_notifier.dart`, `lib/ui/meal_list/meal_list_notifier.dart`, `lib/ui/search/search_notifier.dart`, `lib/ui/meal_detail/meal_detail_notifier.dart`, `lib/ui/favorites/favorites_notifier.dart`, `lib/ui/shopping/shopping_notifier.dart`, `lib/ui/settings/settings_notifier.dart` |
| 8 | Tabs, route with argument, Back | `StatefulShellRoute` with 4 tabs, `/meal/:id`, `PopScope` with a "Discard changes?" dialog on forms | `lib/core/router/app_router.dart`, `lib/ui/shell/app_shell.dart` |
| 9 | Loading / error with Retry / empty | `AsyncStateView<T>` on every data screen | `lib/core/widgets/async_state_view.dart` |
| 10 | REST via a Retrofit-style interface, typed JSON | `MealApi` (retrofit) and DTOs with `json_serializable` | `lib/data/api/meal_api.dart`, `lib/data/api/dto/meal_dto.dart` |
| 11 | Repository + DI | 4 repositories and 2 platform services, all created in providers | `lib/data/repositories/meal_repository.dart`, `lib/di/providers.dart` |
| 12 | drift (2+ tables, reactive query), key-value, airplane mode | 7 tables with `watch()` queries, settings in `shared_preferences`, offline-first lists | `lib/data/db/app_database.dart`, `lib/data/prefs/settings_storage.dart` |
| 13 | WorkManager + notification / DB write + Android 13+ permission | Meal of the day does both; `POST_NOTIFICATIONS` is requested | `lib/background/daily_meal_task.dart`, `lib/background/notification_service.dart`, `android/app/src/main/AndroidManifest.xml` |

| Requirement | How it is met | Where |
|---|---|---|
| 5+ unit tests, 3+ UI tests | 37 unit tests, 28 widget test runs (one of them a navigation test through four screens), 2 database migration tests, 1 integration test on a device | `test/unit/`, `test/widget/`, `test/drift/`, `integration_test/` |
| Static analysis | `flutter analyze`: no issues (`flutter_lints` + `avoid_dynamic_calls`) | `analysis_options.yaml` |
| Structure by layer | `core/`, `domain/`, `data/`, `di/`, `ui/`, `background/` | `lib/` |
| Git | Real commit history (see the note below) | this repository |

### Extra credit

| Feature | Where |
|---|---|
| Offline-first sync: lists and recipes read from drift, refresh writes through | `lib/core/state/offline_first.dart`, `lib/data/repositories/meal_repository.dart` |
| Search with 400 ms debounce; outdated responses are ignored | `lib/ui/search/search_notifier.dart` |
| Periodic background work with constraints (network / Wi-Fi only), cancelled from Settings | `lib/background/background_scheduler.dart`, `lib/ui/settings/settings_notifier.dart` |
| Database migration v1 → v2 with a test | `lib/data/db/app_database.dart`, `test/drift/app_database/migration_test.dart` |
| Signed release build with app icon | `android/app/build.gradle.kts`, `assets/icon/` |
| Adaptive layout: list and recipe side by side on screens wider than 600 dp | `lib/ui/meal_list/meal_list_screen.dart`, `test/widget/adaptive_layout_test.dart` |
| Navigation test through four screens (Home → category → recipe → Shopping), also run as an integration test on a device | `test/widget/navigation_test.dart`, `test/flows/shopping_flow.dart`, `integration_test/app_flow_test.dart` |

## Tests

```bash
flutter analyze
flutter test
```

The tests in `test/` run on fakes only: a fixture-based `FakeMealApi` (`test/fixtures/` holds real API
responses), an in-memory drift database, a fixed clock and fake notification and scheduler
services. No test touches the network or a plugin.

- `test/unit/`: repositories and state holders (offline-first rules, debounce, settings,
  meal of the day, background task, lifecycle refresh, notification taps).
- `test/widget/`: Home loading and error with Retry, recipe, favorites empty state, review and
  shopping forms, accessibility guidelines on six screens in both themes, the adaptive layout
  (side by side in landscape, a separate recipe screen in portrait), and a navigation test
  through the whole app: Home → category → recipe → "Add missing" → Shopping, then Back.
- `test/drift/`: the generated schema migration test plus a data-integrity check.

The same navigation flow also runs as an integration test on a device or emulator, against the
real API (the database is kept in memory, so the data saved on the device is not touched):

```bash
flutter test integration_test
```

## Running the background task by hand

In the app: **Settings → Meal of the day** on (Android asks for the notification permission),
then **Refresh meal of the day now**. It runs the same WorkManager task immediately and replaces
today's meal, so a notification arrives within seconds and "Last updated" changes. The daily
periodic task is registered with a 24-hour interval; Android decides the exact time.

## Known limitations

- Search needs the internet; offline it shows an error with Retry. All other screens work from
  the local database.
- TheMealDB's free tier: search by one ingredient only, no pagination (lists load in full),
  and the test key may not be used in a store release, so the app is not published on Google Play.
- Android only; no accounts, no sync between devices, English only (the same language as the
  API data).
- The release APK is a single universal APK (about 62 MB); `--split-per-abi` would make it smaller.

## Git history

This repository was created on 11 December 2026, so its history starts on that date. The
course asks for commits spread over at least two weeks; this history does not cover that span.
Commit dates are real and were never rewritten or backdated.
