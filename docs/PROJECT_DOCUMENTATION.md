# Forkcast — Project Documentation

Android Development final project · Flutter track · Nov 28, 2026 (revised Dec 11, 2026)

Repository: https://github.com/aishabekbosunova/ForkCast

## 1. Overview

Forkcast is a Flutter app for Android that helps you decide what to cook and carries that decision through to a shopping list. The name blends *fork* and *forecast*: every morning the app gives a "forecast" — the meal of the day.

Meal data comes from the public TheMealDB REST API. Favorites, reviews and the shopping list are stored locally in a drift database, so the main screens work without internet.

**Who it is for:** people who cook at home, ask themselves "what should I cook?" every day, and want saved recipes and a shopping list at hand.

**Core flow (also the demo flow):**

1. In the morning a "Meal of the day" notification arrives. Tapping it opens the recipe.
2. The user ticks the ingredients they already have and adds the rest to the shopping list with one button.
3. In the store, with no internet, the shopping list still works: bought items get checked off.
4. After cooking, the user leaves a review: a rating, a note and the date it was cooked.

**Track:** Flutter (Dart). Reasons: it is the stack used for the course labs and code reviews, and the stack the developer has commercial experience in.

**Platform:** Android only, application id `com.forkcast.app`, minimum Android 7.0 (API 24). Background tasks and notifications are set up and tested on Android only.

**Demo date:** 14 Dec 2026.

## 2. Scope

The guiding rule: the project includes only what the rubric requires and what one developer can reliably build by 14 Dec. Everything else is deliberately left out.

**In scope:**

- Home feed with the meal of the day, categories and world cuisines.
- Search by name (with debounce) and by a single ingredient.
- Recipe screen with ingredients and instructions.
- Favorites with a review form (rating, note, date).
- Shopping list with a form to add and edit items.
- Settings: theme, meal of the day on/off, Wi-Fi only mode, manual run of the background task.
- A WorkManager task that fetches the meal of the day, saves it to the database and shows a notification.
- Home (meal of the day, cuisines, categories), meal lists, every recipe opened at least once, favorites and the shopping list work in airplane mode. Search is the only online-only feature: offline it shows an error with Retry.

**Out of scope (and why):**

| Not doing | Reason |
|---|---|
| Accounts, sign-up, own server | Not required by the rubric; all user data is stored locally |
| Search by several ingredients at once | Premium-only in TheMealDB |
| User recipes with photos and uploading them | The free API does not accept user data |
| Publishing to Google Play | The API test key is allowed for development and education only |
| iOS | The course is about Android; background work on iOS works differently |
| Other UI languages | The whole app is in English, the same language as the API data (meal names, ingredients, instructions), so the UI and the content never mix languages |

## 3. Screens and navigation

The app has 9 screens (the minimum is 4). Navigation is built on `go_router`: four bottom tabs (`NavigationBar`) via `StatefulShellRoute.indexedStack`, each tab with its own screen stack.

| Screen | Route | Where it lives |
|---|---|---|
| Home | `/home` | Tab 1 |
| Meals of a category or cuisine | `/home/list/:type/:value` (type = `category` or `area`) | Inside tab 1 |
| Search | `/search` | Tab 2 |
| Favorites | `/favorites` | Tab 3 |
| Shopping | `/shopping` | Tab 4 |
| Recipe | `/meal/:id` | Above the tabs (opened from any tab and from a notification) |
| Review form | `/meal/:id/review` | Above the recipe |
| Shopping item form | `/shopping/edit` and `/shopping/edit/:itemId` | Inside tab 4 |
| Settings | `/settings` | Above the tabs, via an icon in the Home app bar |

Routes with an argument: `/meal/:id`, `/meal/:id/review`, `/home/list/:type/:value`, `/shopping/edit/:itemId`.

**Back button behavior:**

- Inside a tab, Back closes the top screen of that tab's stack.
- When switching tabs, each tab keeps its stack and scroll position.
- At the root of any tab other than Home, Back switches to Home (`PopScope` in the tab shell). At the root of Home, the app closes.
- If a recipe was opened from a notification, Back goes to Home instead of closing the app: navigation uses `context.go('/home')`, then `context.push('/meal/:id')`.
- A form with unsaved changes asks "Discard changes?" before closing (`PopScope` + `AlertDialog`).

## 4. Features by screen

Every screen that loads data shows four distinct states: loading, error with a Retry button, empty, and data. One shared widget, `AsyncStateView<T>`, takes an `AsyncValue<T>` and handles all of them.

**Offline-first screens never show an empty state instead of an error.** A screen that reads from the database (Home, meal list, recipe) gets two inputs in its notifier: the drift `watch()` stream and the result of the last network refresh. The notifier turns them into one `AsyncValue` by these rules:

| Rows in the database | Last refresh | What the screen shows |
|---|---|---|
| Not empty | Any | Data (if the refresh failed: plus the SnackBar "No connection — showing saved data") |
| Empty | Still running | Loading |
| Empty | Failed | Error with Retry (Retry calls the refresh again) |
| Empty | Succeeded | Empty state |

So an uncached category opened in airplane mode shows "No connection" with Retry, not "No meals in this category yet". This rule has its own unit test (section 12).

### 4.1 Home

- Meal of the day card: large photo, name, category and cuisine. Data is read from the `daily_meals` table, which the background task fills. If there is no entry for today, the repository fetches a random meal itself and writes it to `daily_meals`. If that fetch fails (no network), the card shows the **most recent** `daily_meals` row with the label "From {date}" instead of an error. The card shows an error with Retry only when `daily_meals` is completely empty and the network is unavailable.
- World cuisines: a horizontal `ListView.builder` of chips (Italian, Japanese, Mexican...), read from the `areas` table via `watch()`; a refresh fetches `list.php?a=list` and upserts into it. Tapping one opens the meals of that cuisine.
- Categories: a two-column `GridView.builder` with photo and name. Tapping one opens the meals of that category.
- Pull-to-refresh (`RefreshIndicator`) reloads data from the API.
- Offline: data from the database is shown with a SnackBar "No connection — showing saved data". The error screen appears only when the database is empty and the network is unavailable.

### 4.2 Meals of a category or cuisine

- `GridView.builder` of meal cards (photo + name).
- Offline-first: the list is read from drift via `watch()`; a refresh fetches from the API and upserts into the database.
- Empty state: "No meals in this category yet" (only after a successful refresh that returned nothing).
- Error state: "No connection" + Retry when nothing is cached and the refresh failed (rules at the start of section 4).
- Tapping a card opens `/meal/:id` with a `Hero` animation of the photo.

### 4.3 Search

- Mode switch (`SegmentedButton`): "By name" and "By ingredient".
- "By name": the request is sent 400 ms after the last keystroke (debounce). While the user types, the previous results stay on screen with a thin `LinearProgressIndicator` on top. Responses to outdated queries are ignored.
- "By ingredient": a list of ingredients with images and a filter field. After choosing an ingredient, meals that contain it are shown.
- States: empty field — hint "Enter a meal name"; nothing found — "Nothing found for "X""; network error — message and Retry.
- Search is online-only by design (the API is the only place to search the full catalogue). Offline it shows the network error with Retry; this is part of the demo (section 15, step 8).
- Search results are also saved to the `meals` table, so a recipe opened from the results is available offline.

### 4.4 Recipe `/meal/:id`

- Collapsing header (`SliverAppBar`) with the photo flying in from the card (`Hero`).
- Chips: category and cuisine.
- Ingredients: image, name, measure and an "I have it" checkbox. A checked row smoothly changes its background (`AnimatedContainer`). The checks live in the screen state and survive rotation.
- Instructions: text from the API split into steps by line breaks.
- "♥ Add to favorites" button with a scale animation (`AnimationController`).
- "Add missing to shopping list" button: adds the unchecked ingredients without duplicates for the same recipe. Afterwards a SnackBar "Added N items" with an "Open" action.
- "Leave a review" button (or "Edit review" if one exists) opens the form.
- The recipe is shown from the database first, then completed via `lookup.php` if needed. If full data is missing and the network is unavailable, an error screen with Retry is shown.

### 4.5 Review form `/meal/:id/review`

- Fields: rating 1–5 stars (required), date cooked (`showDatePicker`, not later than today), note (up to 500 characters).
- Validation via `Form` + `TextFormField.validator`; the Save button is disabled until a rating is set.
- Saving creates or updates the favorites row and sets the status to "Cooked". If the meal was not in favorites, it is added.
- A "Delete review" button (edit mode only) with confirmation.
- In edit mode the existing review is loaded from the database first: a progress indicator while loading, then the prefilled form.

### 4.6 Favorites

- `ListView.builder` of saved meals: photo, name, rating stars (if any).
- Filter chips: "All", "Want to try", "Cooked".
- Reactive: adding on the recipe screen shows up here immediately without a manual refresh (`watch()`).
- Swipe to delete (`Dismissible`) with an "Undo" SnackBar.
- Empty state: "Meals you save will appear here" + a "Find a recipe" button.

### 4.7 Shopping

- `ListView.builder` grouped by recipe (group header = meal name; manual items go to an "Other" group).
- A checkbox strikes the item through and mutes its color (`AnimatedContainer`).
- Swipe deletes an item, tap opens the edit form.
- FAB "+" opens the new item form. An app bar action "Clear bought".
- The tab icon shows a `Badge` with the number of unbought items, updated via `watch()`.
- Empty state: "Your shopping list is empty".

### 4.8 Shopping item form

- Fields: name (required, 1–60 characters) and quantity (optional, up to 30 characters, e.g. "2 pcs").
- One form for create and edit: with an `itemId`, fields are prefilled from the database. While the item loads, the form shows a progress indicator; if the item no longer exists (deleted in another tab), it shows "This item no longer exists" with a Back button instead of an empty form.

### 4.9 Settings

- Theme: "System" / "Light" / "Dark". Saved in `shared_preferences` and restored after restart.
- "Meal of the day": a switch. Turning it on asks for notification permission and registers the periodic task; turning it off cancels it. The screen only calls `SettingsNotifier`; the notifier calls the injected `NotificationService` and `BackgroundScheduler` (section 6).
- "Wi-Fi only": re-registers the task with the `NetworkType.unmetered` constraint (`BackgroundScheduler.reschedule`).
- "Refresh meal of the day now" button: a one-off WorkManager task (`BackgroundScheduler.runNow`). Needed for the demo, since the periodic task does not run on command.
- A "Last updated: date, time" line from the `daily_meals` table, read through `MealRepository.watchLatestDailyMeal()` — the visible result of the background task. Before the first run it reads "Not updated yet".
- "About": version and data source "Data: TheMealDB".

## 5. Data source: TheMealDB API

The app uses the free TheMealDB REST API with the public test key `1`, which is allowed for development and education. It is not a secret: the key is published in the API docs, so the "no keys in git" rule is not broken. The README states this explicitly.

Base URL: `https://www.themealdb.com/api/json/v1/1/`

| Endpoint | Purpose | Used in |
|---|---|---|
| `random.php` | A random meal with full data | Meal of the day (background task, Home) |
| `categories.php` | Categories with photo and description | Home |
| `list.php?a=list` | List of cuisines (areas) | Home |
| `list.php?i=list` | List of ingredients | Search by ingredient |
| `filter.php?c={category}` | Meals of a category (summary) | Meal list |
| `filter.php?a={area}` | Meals of a cuisine (summary) | Meal list |
| `filter.php?i={ingredient}` | Meals with an ingredient (summary) | Search by ingredient |
| `search.php?s={query}` | Search by name (full data) | Search by name |
| `lookup.php?i={id}` | Full recipe by id | Recipe screen |

**Images:**

- The meal photo comes in `strMealThumb`. Grids use the smaller version with the `/preview` suffix; the recipe screen uses the full one.
- Ingredient image: `https://www.themealdb.com/images/ingredients/{name}-small.png`.
- All images load through `cached_network_image` with a placeholder and an error widget.

**Response quirks to handle:**

- Lists come wrapped as `{"meals": [...]}` or `{"categories": [...]}`. When nothing is found, the server returns `"meals": null`, not an empty array. The DTO declares the field as `List<MealDto>?`; the repository turns `null` into an empty list.
- Ingredients do not come as an array but as fields `strIngredient1...strIngredient20` and `strMeasure1...strMeasure20`, some of them empty or `null`. They are collected into a list with `@JsonKey(readValue: ...)` in `MealDto`.
- `filter.php` returns only id, name and photo. The full recipe is loaded via `lookup.php` when the recipe screen opens.
- In `filter.php?i=`, spaces in the ingredient name are replaced with `_` (e.g. `chicken_breast`).

**Free tier limits:** at most 100 items per list; filtering by several ingredients and "10 random meals" are premium-only; publishing to an app store with the test key is not allowed. The API has no pagination, so lists load in full.

**First step:** open every endpoint in a browser, save the real responses to `test/fixtures/*.json` and check the field names. The same files are used in the parsing tests.

## 6. Architecture and project structure

The UI only renders state, and every data access goes through an injected repository. This is exactly what the rubric's Architecture row (20 points) checks first.

```mermaid
flowchart LR
    UI["UI screens<br/>widgets, render state only"] -- events --> SH["State holders<br/>Notifier / AsyncNotifier"]
    SH -- calls --> R["Repositories<br/>single source of truth"]
    R -- calls --> API["MealApi<br/>retrofit + dio"]
    R -- calls --> DB["AppDatabase<br/>drift"]
    R -- calls --> P["SettingsStorage<br/>shared_preferences"]
    BG["Background task<br/>own isolate"] -- same repository code --> R
    BG --> N["Notification"]
    DB -. "watch() streams" .-> SH
```

*App layers — calls and data flow.* Solid arrows are calls; the dashed line is data coming back as a stream. The background task uses the same repository, so whatever it writes shows up on screen immediately.

**Layer rules:**

- UI (widgets) read providers with `ref.watch` and call Notifier methods with `ref.read(...notifier)`. Screen files have no imports of `dio`, `drift`, `shared_preferences` or the `data/` folder.
- State holders: every screen has its own `Notifier` or `AsyncNotifier` (for example `FavoritesNotifier` holds the selected filter chip and the list stream). `StreamProvider` is used only for small app-wide values that are not a screen's state, such as the unbought-items count for the tab badge. State holders call repositories and services, never `dio`, drift or plugins directly.
- Platform services are injected too: `NotificationService` (wraps `flutter_local_notifications`: init, permission request, show, tapped-notification ids) and `BackgroundScheduler` (wraps `Workmanager`: register, re-register, cancel, run now). Widgets never call these plugins; `SettingsNotifier` calls the services, and tests replace them with fakes.
- Repositories are the single source of truth. They decide where data comes from, map DTOs and database rows to domain models, and turn `dio` errors into `AppFailure`.
- Data sources: `MealApi` (retrofit), `AppDatabase` (drift), `SettingsStorage` (shared_preferences).
- DI: all dependencies are created in providers in `lib/di/providers.dart`: `dioProvider`, `mealApiProvider`, `databaseProvider`, `settingsStorageProvider`, `mealRepositoryProvider`, `favoritesRepositoryProvider`, `shoppingRepositoryProvider`, `settingsRepositoryProvider`, `notificationServiceProvider`, `backgroundSchedulerProvider`. Tests replace them with `ProviderScope(overrides: ...)`.
- The background task runs in a separate isolate and builds its own `AppDatabase` and `MealApi`, but uses the same `MealRepository` class as the app.

**Folder structure (by layer):**

```
lib/
  main.dart                     # init, ProviderScope, Workmanager.initialize
  app.dart                      # MaterialApp.router, themes
  core/
    theme/app_theme.dart        # ColorScheme.fromSeed, light and dark
    router/app_router.dart      # go_router, StatefulShellRoute
    error/app_failure.dart      # sealed class AppFailure
    extensions/                 # BuildContext and String extensions
    widgets/                    # AsyncStateView, MealImage, EmptyView, ErrorView
  domain/
    models/                     # Meal, MealSummary, Category, Ingredient, Favorite, ShoppingItem
  data/
    api/meal_api.dart           # retrofit interface
    api/dto/                    # MealDto, CategoryDto, ... (json_serializable)
    db/app_database.dart        # drift: tables, DAOs, migrations
    prefs/settings_storage.dart
    repositories/               # MealRepository, FavoritesRepository, ShoppingRepository, SettingsRepository
  di/
    providers.dart              # dependency graph
  ui/
    shell/                      # shell with NavigationBar + app_lifecycle_notifier.dart
    home/                       # home_screen.dart + home_notifier.dart
    meal_list/
    search/
    meal_detail/
    review/
    favorites/
    shopping/
    settings/
  background/
    callback_dispatcher.dart    # @pragma('vm:entry-point')
    daily_meal_task.dart
    notification_service.dart   # NotificationService (injected via notificationServiceProvider)
    background_scheduler.dart   # BackgroundScheduler (injected via backgroundSchedulerProvider)
test/
  fixtures/  unit/  widget/
integration_test/
```

Each `ui/<screen>/` folder holds the screen file and its state holder file. Screen files contain no HTTP or SQL code.

## 7. Data model

The drift database has 7 tables (the minimum is 2). The theme setting and the background task flags live in `shared_preferences`.

### 7.1 drift tables

| Table | Key fields | Purpose |
|---|---|---|
| `categories` | `name` (PK), `thumbUrl`, `description`, `updatedAt` | Category cache for Home and airplane mode |
| `areas` | `name` (PK), `updatedAt` | Cuisine list for Home and airplane mode |
| `meals` | `id` (PK), `name`, `thumbUrl`, `category?`, `area?`, `instructions?`, `detailsLoaded`, `updatedAt` | Meal cache. Summary rows from `filter.php` are completed with full data from `lookup.php` |
| `meal_ingredients` | `mealId` (FK → meals), `position`, `name`, `measure`; PK (`mealId`, `position`) | Recipe ingredients, one-to-many |
| `favorites` | `mealId` (PK, FK → meals), `addedAt`, `status` (`wantToTry` / `cooked`), `rating?`, `note?`, `cookedOn?` | Favorites and reviews |
| `shopping_items` | `id` (autoincrement), `name`, `measure?`, `mealId?` (FK → meals), `isChecked`, `createdAt` | Shopping list |
| `daily_meals` | `date` (PK, `YYYY-MM-DD` string), `mealId` (FK → meals), `fetchedAt` | Meal of the day history, written by the background task |

**Linking meals to lists.** `filter.php?c=` does not return the category inside the meals, but the repository knows which category it requested and writes it to `meals.category`. Same for `area`. A category list is read with `WHERE category = ?`.

**Upsert without data loss.** A summary row from `filter.php` must not wipe instructions that are already loaded. So on key conflict only `name`, `thumbUrl` and the non-empty fields passed in are updated (drift: `insert(..., onConflict: DoUpdate(...))` with a companion whose other fields are `Value.absent()`). There is a dedicated unit test for this.

**Reactive queries (`watch()`):**

- favorites list with meal data (JOIN `favorites` + `meals`);
- shopping list (LEFT JOIN `shopping_items` + `meals` for the group name);
- number of unbought items for the badge;
- meals of a category / cuisine, categories, areas (cuisines);
- a recipe by id with ingredients and an "in favorites" flag;
- the latest meal of the day (`ORDER BY date DESC LIMIT 1`): today's row if it exists, otherwise the most recent one.

**Migrations.** Schema v1 has all tables except `daily_meals` and no `rating`, `note`, `cookedOn` fields in `favorites`. Schema v2 adds the `daily_meals` table and the review fields. This matches the order of work: the review form and the background task come after lectures 22–24. Before changing the schema, v1 is saved with `dart run drift_dev make-migrations`; the migration is written in `onUpgrade` with `stepByStep` and checked with a generated test. Important: v1 must be saved before the first table change, otherwise the migration test has nothing to compare against.

**One database for two isolates.** The database is opened via `drift_flutter` (`driftDatabase(name: 'forkcast', native: DriftNativeOptions(shareAcrossIsolates: true))`). This way the app and the background task do not conflict on concurrent writes, and the background task's write shows up in the open app right away.

### 7.2 shared_preferences keys

| Key | Type | Default |
|---|---|---|
| `theme_mode` | String (`system` / `light` / `dark`) | `system` |
| `daily_meal_enabled` | bool | `false` |
| `wifi_only` | bool | `false` |

`SharedPreferencesAsync` is used: it reads values directly from storage without an in-memory cache. This matters for the background task in another isolate, which could otherwise see a stale value.

## 8. Background work and notifications

There is one WorkManager task — Meal of the day. It both updates the database and shows a notification, so its result is visible even without notification permission (the card on Home and the "Last updated" line in Settings).

**What the task does (`background/daily_meal_task.dart`):**

1. Opens its own `AppDatabase`, `Dio` + `MealApi` and builds the same `MealRepository` from them. Riverpod providers are not available in the background isolate, so dependencies are created by factory functions in `di/` that the providers also use.
2. Calls `repository.refreshDailyMeal()`: `random.php` request → upsert into `meals` and `meal_ingredients` → a row in `daily_meals` for today.
3. If permission is granted, shows a notification "Meal of the day: {name}" with payload = meal id.
4. Returns `true` on success and `false` on a network error so WorkManager retries. Closes the database before exiting.

**Registration:**

- `callbackDispatcher` is a top-level function with `@pragma('vm:entry-point')`. `Workmanager().initialize(callbackDispatcher)` is called in `main()`.
- Periodic task: `registerPeriodicTask('daily-meal', 'dailyMealTask', frequency: Duration(hours: 24), constraints: Constraints(networkType: wifiOnly ? NetworkType.unmetered : NetworkType.connected))`. Registered when Meal of the day is turned on in Settings.
- Settings change (Wi-Fi): first `cancelByUniqueName('daily-meal')`, then a new registration with the new constraints.
- Turning off: `cancelByUniqueName('daily-meal')`.
- Manual run (button in Settings): `registerOneOffTask('daily-meal-now', 'dailyMealTask')` — the same task, runs within seconds.
- The minimum interval for a periodic task on Android is 15 minutes, and the exact run time is not guaranteed. So the demo uses the manual run only.

**Notifications (`flutter_local_notifications`):**

- `<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>` is added to `AndroidManifest.xml`.
- The Android 13+ permission is requested when Meal of the day is turned on: `AndroidFlutterLocalNotificationsPlugin.requestNotificationsPermission()`. If the user declines, the task still updates the database, and Settings shows the hint "Notifications are turned off in system settings".
- A separate "Meal of the day" channel with default importance.
- The plugin is initialized both in the app and inside the background task.
- `flutter_local_notifications` needs core library desugaring enabled in `android/app/build.gradle`. Without it the build fails; the exact lines come from the package README for the installed version.

**Tapping the notification opens the recipe:**

- App running: the `onDidReceiveNotificationResponse` callback passes the id to the router.
- Cold start: `main()` reads `getNotificationAppLaunchDetails()` and passes the id to the router as the initial navigation.
- In both cases: `go('/home')`, then `push('/meal/$id')` (see section 3, Back button).

**App lifecycle (requirement 6).** The decision logic lives in a state holder, not in the widget:

- The root widget's `State` creates an `AppLifecycleListener` in `initState` and disposes it in `dispose`. Its callbacks contain one line each: `onResume: () => ref.read(appLifecycleProvider.notifier).onResumed()` and `onPause: () => ref.read(appLifecycleProvider.notifier).onPaused()`.
- `AppLifecycleNotifier` (`lib/ui/shell/app_lifecycle_notifier.dart`) does the work. `onPaused()` stores the time the app went to the background. `onResumed()` checks whether more than 30 minutes have passed or the date has changed; if so it calls `HomeNotifier.refresh()` (new meal of the day and categories). It also asks `NotificationService` for the current permission status, so Settings updates if the user turned notifications on in system settings.
- The 30-minute rule takes the current time from an injected `clockProvider`, so it is covered by a unit test (section 12).

**Rotation:** state lives in providers and in widget `State` objects, which survive orientation changes. Checked manually on a form with typed text, on search and on the ingredient checkboxes.

## 9. Tech stack

The core libraries come from the Flutter track column in the requirements. Additions beyond that column, each with a reason: `drift_flutter` (opens the database; part of the drift project), `fake_async` (controls time in the debounce test), `integration_test` (Flutter SDK; navigation test) and `flutter_launcher_icons` (launcher icon for the release build). Toolchain on the development machine: Flutter 3.47.9 (stable), Dart 3.13.7. Package versions are the latest stable ones at the start; `pubspec.lock` is committed so the build is reproducible. After adding all packages on day one, the project is built and run on an emulator so version conflicts surface immediately.

| Purpose | Packages |
|---|---|
| State and DI | `flutter_riverpod` |
| Navigation | `go_router` |
| Networking | `dio`, `retrofit`, `json_annotation`; dev: `retrofit_generator`, `json_serializable`, `build_runner` |
| Database | `drift`, `drift_flutter`; dev: `drift_dev` |
| Settings | `shared_preferences` |
| Images | `cached_network_image` |
| Background work | `workmanager`, `flutter_local_notifications` |
| Tests | `flutter_test`, `mocktail`, `integration_test` (SDK); dev: `fake_async` |
| Analysis | `flutter_lints` |
| Icon (extra credit) | dev: `flutter_launcher_icons` |

**Why Riverpod without code generation.** Providers are written by hand (`NotifierProvider`, `AsyncNotifierProvider`, `StreamProvider`), without `riverpod_generator`. Less generated code, lower risk of version conflicts with other generators, and easier to explain at the defense what exactly gets created.

Generated files (`*.g.dart`) are committed so the project builds right after `flutter pub get`. They are excluded from analysis in `analysis_options.yaml` (`exclude: ['**/*.g.dart']`).

### 9.1 Dart 3 features (language requirement)

Each feature is used in a specific place that can be shown at the defense.

| Feature | Where and why |
|---|---|
| Null safety | DTOs with nullable fields for incomplete API responses; domain models without `null` where a value is required |
| Sealed classes | `sealed class AppFailure` with `NetworkFailure`, `ServerFailure`, `NotFoundFailure`, `UnknownFailure`. `ErrorView` picks text and icon with an exhaustive `switch` |
| Records | An ingredient as `({String name, String measure})`; refresh result `({int added, bool fromNetwork})` |
| Extensions | `MealDto.toDomain()` and `MealDto.toCompanion()` for mapping; `BuildContext.colors` and `BuildContext.textStyles` for theme access |
| Generics | `AsyncStateView<T>`; `Future<T> guardRequest<T>(Future<T> Function() call)` in the repository turns `DioException` into `AppFailure` |
| Pattern matching | `switch` over `AsyncValue` and `AppFailure` |

### 9.2 Widgets, animation, accessibility

- `StatelessWidget` — cards, empty states, `ErrorView`. `StatefulWidget` — forms, the search field, the "♥" button, the root widget with `AppLifecycleListener`.
- `initState` / `dispose`: `TextEditingController`, `AnimationController`, `AppLifecycleListener`.
- Animation: `Hero` (photo from card to recipe, tag `meal-image-{id}`), `AnimatedContainer` (ingredient and shopping rows), `AnimationController` + `ScaleTransition` (the "Add to favorites" heart).
- Accessibility: `Semantics(label: 'Photo of {name}', image: true)` on photos; `tooltip` on every `IconButton`; the heart's semantic label switches between "Add to favorites" and "Remove from favorites"; the star rating reads as "Rating 4 of 5"; tap targets at least 48 dp; the UI is checked with a large font on the emulator (`adb shell settings put system font_scale 1.3`, then back to `1.0`).

### 9.3 Theme

- `ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: ..., brightness: ...))` for light and dark themes. The seed is a warm tomato orange, defined in one place: `core/theme/app_theme.dart`.
- Rule: UI code has no `Color(0x...)` or `Colors.*`, only `context.colors.*` and `context.textStyles.*`. Checked with a search over `lib/ui` before submission.
- The theme mode (`ThemeMode`) comes from `SettingsNotifier`, which reads and saves `theme_mode`.

## 10. Mapping to the core requirements

All 13 items are covered. The requirements PDF does not list items 4 and 5 separately, but the rubric's UI and UX row refers to rows 1–5 and to class 8, so here they are treated as animation and accessibility (this reading is to be confirmed with the instructor). The README must point to the **file** that meets each requirement, so the table below names files, not folders. These file names are fixed now; if a file is renamed during implementation, the README table is updated in the same commit.

| # | Requirement | How it is met | Where in code |
|---|---|---|---|
| 1 | 4+ screens: list, detail, form | 9 screens; the review and shopping item forms create and edit data | `lib/core/router/app_router.dart` (all 9 routes), `lib/ui/meal_list/meal_list_screen.dart`, `lib/ui/meal_detail/meal_detail_screen.dart`, `lib/ui/shopping/shopping_item_form_screen.dart`, `lib/ui/review/review_form_screen.dart` |
| 2 | Lazy list / grid with real data | `GridView.builder` for categories and meals, `ListView.builder` for favorites and shopping; data from the API and drift. Images via `cached_network_image` with placeholder and error | `lib/ui/home/home_screen.dart`, `lib/ui/meal_list/meal_list_screen.dart`, `lib/core/widgets/meal_image.dart` |
| 3 | Material 3, custom scheme, light and dark, colors from the theme | `ColorScheme.fromSeed` for both themes, colors only via `context.colors` | `lib/core/theme/app_theme.dart`, `lib/core/extensions/context_extensions.dart` |
| 4 | Animation | `Hero`, `AnimatedContainer`, `AnimationController` | `lib/ui/meal_detail/meal_detail_screen.dart`, `lib/ui/meal_detail/favorite_button.dart`, `lib/ui/shopping/shopping_screen.dart` |
| 5 | Accessibility | `Semantics`, `tooltip`, 48 dp, large font | `lib/core/widgets/meal_image.dart`, `lib/ui/meal_detail/favorite_button.dart`, `lib/ui/review/rating_input.dart` |
| 6 | Lifecycle: rotation and background | State in providers; `AppLifecycleListener` forwards events to `AppLifecycleNotifier`, which refreshes data on return | `lib/app.dart`, `lib/ui/shell/app_lifecycle_notifier.dart` |
| 7 | State holder, no logic in UI | A `Notifier` / `AsyncNotifier` per screen | `lib/ui/home/home_notifier.dart`, `lib/ui/meal_list/meal_list_notifier.dart`, `lib/ui/search/search_notifier.dart`, `lib/ui/meal_detail/meal_detail_notifier.dart`, `lib/ui/favorites/favorites_notifier.dart`, `lib/ui/shopping/shopping_notifier.dart`, `lib/ui/settings/settings_notifier.dart` |
| 8 | Tabs + route with argument + Back button | `StatefulShellRoute`, `/meal/:id`, `PopScope` | `lib/core/router/app_router.dart`, `lib/ui/shell/app_shell.dart` |
| 9 | Loading / error with retry / empty | `AsyncStateView<T>` on every data screen | `lib/core/widgets/async_state_view.dart` |
| 10 | REST via a Retrofit-style interface, typed JSON models | `MealApi` (retrofit) + DTOs with `json_serializable` | `lib/data/api/meal_api.dart`, `lib/data/api/dto/meal_dto.dart` |
| 11 | Repository + DI | 4 repositories and 2 platform services, all dependencies via providers | `lib/data/repositories/meal_repository.dart`, `lib/di/providers.dart` |
| 12 | drift (2+ tables, reactive query), key-value, airplane mode | 7 tables, `watch()`, `theme_mode` in `shared_preferences`, offline-first lists | `lib/data/db/app_database.dart`, `lib/data/prefs/settings_storage.dart` |
| 13 | WorkManager + notification or DB write + Android 13+ permission | Meal of the day does both; `POST_NOTIFICATIONS` request | `lib/background/daily_meal_task.dart`, `lib/background/notification_service.dart`, `android/app/src/main/AndroidManifest.xml` |

Rows for the other mandatory requirements, also copied into the README:

| Requirement | How it is met | Where |
|---|---|---|
| 5+ unit tests, 3+ UI tests | 11 unit tests, 5 widget tests (section 12) | `test/unit/`, `test/widget/` |
| Static analysis | `flutter analyze` with 0 issues, `flutter_lints` | `analysis_options.yaml` |
| Structure by layer | `core/`, `domain/`, `data/`, `di/`, `ui/`, `background/` | `lib/` |
| Git | Shared repository, 15+ meaningful commits (section 13.3) | https://github.com/aishabekbosunova/ForkCast |

## 11. Extra credit

Maximum +10 (up to +2 per feature). The plan is 5 features, three of which are already part of the architecture above. Two more are in reserve and are built only if time allows.

| Feature | Status | How Forkcast does it |
|---|---|---|
| Offline-first sync | Planned | Every list and detail screen (Home, meal lists, recipe, favorites, shopping) reads only from drift; a refresh fetches from the API and upserts (sections 4 and 7). Search is the one deliberate exception and is described as online-only, so the claim is not overstated |
| Search with debounce | Planned | 400 ms; previous results stay on screen, outdated responses are ignored (section 4.3) |
| Periodic background work with constraints + cancel from settings | Planned | Every 24 hours, network constraint (any or Wi-Fi only), cancelled with a switch (section 8) |
| Database migration with a test | Planned | v1 → v2: `daily_meals` table and review fields; test on drift schemas (section 7) |
| Release build | Planned | Signed APK, app name "Forkcast", icon via `flutter_launcher_icons`. The `.jks` key and `key.properties` are in `.gitignore` |
| Navigation test through 3 screens | Reserve | `integration_test`: Home → Category → Recipe → "Add to shopping list" → Shopping, with a fake API via overrides |
| Adaptive layout | Reserve | On widths > 600 dp the meal list is on the left and the recipe on the right (`LayoutBuilder`) |
| Post with an image | Not doing | The free API does not accept uploads, so a real upload is impossible |

The reserve features are insurance in case the instructor does not give full 2 points for one of the first five.

## 12. Testing

The plan is 11 unit tests and 5 widget tests against a minimum of 5 and 3. The requirement says unit tests target **state holders and repositories using fakes instead of the real API**, so every unit test below goes through a repository or a notifier; DTO parsing is checked through the repository, not on its own. The margin covers the case where some test is not counted. `flutter test` must pass in full.

**Tools:**

- Repositories are tested with `FakeMealApi` (a hand-written implementation of the interface that answers with data from `test/fixtures`) and an in-memory database `AppDatabase(NativeDatabase.memory())`.
- Network errors are simulated with `mocktail`: `when(() => api.lookup(any())).thenThrow(DioException(...))`.
- Notifiers are tested via `ProviderContainer(overrides: [...])`, widgets via `ProviderScope(overrides: [...])` with fake repositories. `NotificationService`, `BackgroundScheduler` and `clockProvider` are replaced with fakes, so no test touches a plugin or the real clock.
- `cached_network_image` does not hit the network in widget tests: the image is wrapped in `MealImage`, which is replaced with a stub in tests.

**Unit tests (`test/unit/`):**

1. `MealRepository.refreshMeal` (fake API answering with the `lookup.php` fixture) stores the ingredients from fields 1–20 in `meal_ingredients`, skipping empty and `null` ones.
2. `MealRepository.searchByName` turns a `{"meals": null}` response into an empty list, not an error.
3. `MealRepository.refreshCategory` saves meals to the database, and `watchCategory` emits them.
4. `MealRepository`: upserting a summary row does not wipe saved instructions.
5. `MealRepository`: a `DioException` with a timeout or connection error becomes `NetworkFailure`.
6. `ShoppingRepository.addMissing` adds only unchecked ingredients and does not duplicate them on a second tap.
7. `SearchNotifier`: fast typing "c" → "ch" → "chi" sends a single API request (`fakeAsync` from `package:fake_async`).
8. `SettingsNotifier` saves the theme and reads it back (fake `SettingsStorage`).
9. `MealListNotifier`: empty database + failed refresh → error state; empty database + successful empty refresh → empty state (rules in section 4).
10. `MealRepository.watchLatestDailyMeal` returns the most recent `daily_meals` row when there is none for today.
11. `AppLifecycleNotifier`: resuming after 31 minutes calls the Home refresh, resuming after 5 minutes does not (fake clock).

**Widget tests (`test/widget/`):**

1. Home: first a loading indicator, then categories from a fake repository.
2. Error: the message and a Retry button are shown; tapping it triggers a reload.
3. Favorites with no data show the empty state.
4. Review form: without a rating, Save is disabled; a note longer than 500 characters shows a validation error.
5. Shopping form: an empty name is not saved; a filled one calls `save` on the repository.

Extra tests: the v1 → v2 migration test (generated by drift) and, if time allows, an `integration_test` for navigation.

Manual check before the demo (checklist in section 15): rotation, airplane mode, dark theme, restart, notification on Android 13+.

## 13. Code quality and README

### 13.1 Static analysis

- `flutter_lints` is enabled in `analysis_options.yaml`; generated files are excluded.
- Before every commit: `dart format .` → `flutter analyze` (zero issues) → `flutter test`. Warnings must not pile up until the end: fixing one issue right away is easier than forty on the last evening.
- Manual architecture check: `lib/ui/` has no imports of `package:dio`, `package:drift`, `package:shared_preferences` or `data/` (folder search), and no `Color(0x` or `Colors.`.

### 13.2 README

Required sections:

1. What the app does — 2–3 sentences from section 1.
2. Track and why — Flutter: the labs use it, and there is commercial experience with it.
3. Screenshots — light and dark theme: Home, Recipe, Shopping (folder `docs/screenshots/`).
4. Setup — `flutter pub get` → (after model changes) `dart run build_runner build --delete-conflicting-outputs` → `flutter run`; the Flutter version from `flutter --version`.
5. API — TheMealDB, base URL, list of endpoints, a note about the test key.
6. Requirements table — the table from section 10 with exact file paths, plus rows for tests and extra credit.

Also: an architecture diagram, how to run the tests, how to run the background task manually, known limitations (section 2), and the Git note from section 13.3.

Screenshots are taken from the Pixel 7 emulator with `adb exec-out screencap -p`, once in light and once in dark theme.

### 13.3 Git and repository

- Repository: https://github.com/aishabekbosunova/ForkCast. The owner adds the instructor as a collaborator (GitHub → Settings → Collaborators) — this is the one step that must be done by hand in the GitHub web interface.
- At least 15 meaningful commits by the demo. One commit = one finished step that builds and passes `flutter analyze` and `flutter test` (for example "Add drift schema v1", "Add review form with validation"). No empty commits, no commits split up only to raise the count.
- **Known deviation:** the requirement asks for commits spread over at least 2 weeks. The repository was created on 11 Dec, so the history covers 11–14 Dec. Commit dates are never rewritten or backdated; the README states the real time span openly.
- No secrets in Git: `.gitignore` contains `key.properties`, `*.jks`, `*.keystore` and `local.properties`. The only API key in the code is TheMealDB's public test key `1` (section 5).
- `pubspec.lock` and generated `*.g.dart` files are committed so a fresh clone builds.

## 14. Work plan until the 14 Dec demo

The original plan started on 28 Nov; the work actually starts on 11 Dec, so the plan is compressed into 4 days. All lectures (classes 22–24, the last on 3 Dec) are already done, so nothing waits for course material. The toolchain is already installed and checked on the development machine: Flutter 3.47.9, Android SDK 35–37, a Pixel 7 emulator with Android 15 (API 35), and the JDK `keytool` for signing.

Each step ends with an app that builds, green `flutter analyze` and `flutter test`, and a commit pushed to GitHub.

- **11 Dec — documentation and skeleton:** revised documentation; `flutter create`, all packages, first build on the emulator; theme, router with 4 tabs, API fixtures, DTOs, `MealApi`.
- **12 Dec — data and main screens:** drift schema v1 saved with `make-migrations` before any change; repositories with offline-first; Home, meal list, recipe, favorites, shopping list and item form, search; unit tests for the repositories written alongside.
- **13 Dec — v2, background work, quality:** schema v2 with the migration test; review form; Settings; WorkManager task, notifications, opening a recipe from a notification, `AppLifecycleNotifier`; widget tests; launcher icon and signed release APK; light and dark screenshots; README.
- **14 Dec, before the demo:** checklist from section 15 on the latest commit; the developer rehearses the answers.

If time runs short, cuts are made in this order: the reserve extra-credit features (navigation test, adaptive layout) are not started; then the release build. Core requirements, tests and the README are never cut.

## 15. Demo script and defense prep

The demo follows the rubric: each step shows a specific criterion. Length is about 7 minutes. It runs on the Pixel 7 emulator with Android 15 (API 35, so the Android 13+ permission prompt is shown), where the app has already been launched and has filled its cache.

| Step | What to show | Criterion |
|---|---|---|
| 1 | Launch, Home: meal of the day, cuisines, categories | Live demo, UI |
| 2 | Category → recipe (`Hero`), ingredient checkboxes, rotate the screen — the checks stay | UI, Lifecycle |
| 3 | "Add missing" → the badge on the Shopping tab updates by itself | Data (reactivity) |
| 4 | ♥ to favorites, review form with validation, favorites with a filter | UI, Data |
| 5 | Search: typing with debounce, "by ingredient" mode | Network, extra credit |
| 6 | Settings: dark theme → close the app → reopen, the theme is kept | Data (setting) |
| 7 | "Refresh meal of the day now" → notification → tap opens the recipe; Home shows the new meal of the day | Data (background task) |
| 8 | Airplane mode: Home, category, favorites, shopping work; search shows an error with Retry | Live demo (airplane mode), Async UI |
| 9 | Terminal: `flutter test` and `flutter analyze` | Tests and quality |
| 10 | Code: the data path from a button to the database | Explanation |

**Checklist for the day before the demo:**

- A clean install from a fresh clone of the repository builds and runs
- The app was opened online and filled its cache (Home, 2–3 categories, 2–3 recipes)
- Notification permission is reset to show the system prompt (`adb shell pm revoke com.forkcast.app android.permission.POST_NOTIFICATIONS`)
- Airplane mode checked end to end
- `flutter test` and `flutter analyze` are green on the latest commit
- Release APK built and installed as a backup
- README with screenshots pushed to the repository

**"Why X?" questions and short answers:**

- **Why Riverpod?** Providers are both the state holder and the DI graph, they are replaced in tests with one override, and state does not depend on `BuildContext`.
- **Why drift and not Hive?** Relations between tables are needed (JOIN of favorites with meals), along with type-safe queries, `watch()` and tested migrations.
- **Why offline-first?** One source of truth for the UI, works without network, and the background task writes to the same database so the screen updates by itself.
- **Why TheMealDB?** Free, no sign-up, with images and search; its limits are known and documented.
- **What if the API goes down?** The app shows the cache, and where there is no cache, an error with retry.

**Code pieces to walk through (pick one and rehearse):**

1. Collecting ingredients from 20 fields with `readValue` in `MealDto`.
2. `MealRepository.refreshCategory`: network → upsert → `watch()` → screen.
3. The background task's `callbackDispatcher`: its own dependencies in another isolate.

## 16. Risks and mitigations

The main risk is time, not technology: work starts on 11 Dec, three days before the demo. The cut order in section 14 decides what goes first.

| Risk | What we do |
|---|---|
| Package or generator version conflicts | All packages are added on day one and the project is built right away; Riverpod without a generator; `pubspec.lock` committed |
| Build fails because of `flutter_local_notifications` | Desugaring and Gradle settings per the package README, on day one |
| API unavailable during the demo | Cache filled in advance; airplane mode is part of the demo anyway; the README screenshots show the online screens |
| The periodic task does not run on command | The demo uses a one-off task via the Settings button |
| The background task is killed by vendor battery saving | Demo on the Pixel 7 emulator, not on a phone with an aggressive vendor skin |
| The database is used by the app and the background task at once | `shareAcrossIsolates: true` in `drift_flutter` |
| The background task reads stale settings | `SharedPreferencesAsync` without an in-memory cache |
| No migration test because schema v1 was not saved | `make-migrations` right after v1 is finished, before any table change |
| API field names differ from what is expected | On day one, save real responses to `test/fixtures` and write DTOs from them |
| Lack of time hurts tests and the README | Tests are written alongside the code; reserve extra-credit features are dropped first (section 14) |
| Git history shorter than 2 weeks | Stated openly in the README; commits stay real and meaningful (section 13.3) |
