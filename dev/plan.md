# Where Is My Bus SG Growth Implementation Plan (iOS first, then Android)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. In this harness the plan is run one task per iteration by [playbooks/loop.md](../../playbooks/loop.md). **Where Is My Bus SG is published: every PR targets branch `growth`, never `main`.** **Tasks 1 and 11–15 need Xcode: run this loop on the Mac.**

**Goal:** Grow the iOS app in one big update (iOS 2.0), then launch on Android:
- **iOS 2.0:**
  - search, honest live/scheduled times, named favourites;
  - a route view with first/last bus, and a map;
  - Home and Lock Screen widgets;
  - a Live Activity countdown and arrival reminders;
  - get-off alerts;
  - Siri and a Control Center control.
- **Android launch:** the shared features plus a widget, a quick-settings tile, and alerts that run as foreground services.

**Architecture:** Extend the existing layers; don't restructure.
- Provider, Hive and dio stay.
- New pure-Dart logic lives in `lib/core/` and `lib/services/`, where it can be unit-tested:
  - `SearchService`;
  - `ArrivalTrust`;
  - `RouteRepository`;
  - `WidgetSnapshot`;
  - `AlertRules`;
  - `AlightTracker`.
- **iOS native pieces are small Swift targets** that share one `ios/Shared/` folder (`LtaClient.swift`, `SnapshotParser.swift`):
  - a WidgetKit extension (widgets, the Live Activity UI, the Control Center control);
  - App Intents (Siri, Shortcuts, tap-to-refresh).
- **Flutter talks to them through** `home_widget` (App Group data), `live_activities` (ActivityKit), and `flutter_local_notifications`.
- **Android native pieces come last:** Kotlin `AppWidgetProvider`, `TileService`, and foreground services.
- `PlatformFeatures` hides each feature until it has shipped on that platform.

**Tech Stack:** the existing stack plus:
- `home_widget`, `live_activities`, `flutter_local_notifications`, `workmanager` (iOS `BGAppRefreshTask` via its iOS support, or a small method channel), `flutter_map`, `latlong2`, a tile cache, `in_app_review`, `url_launcher`, `package_info_plus`;
- later for Android: `flutter_foreground_task` and `dynamic_color`.

**Spec:** [dev/spec.md](spec.md) (master copy in the harness at `docs/specs/2026-12-01-where-is-my-bus-growth-design.md`). Research: [research/2026-12-01-where-is-my-bus-growth.md](../../research/2026-12-01-where-is-my-bus-growth.md).

**Order at a glance:**

| Tasks | What | Ships in |
|---|---|---|
| 0–10 | Setup, platform basics, data, search, honest ETA, favourites, polish, route view, map, widget snapshot | iOS 2.0 |
| 11–14 | iOS widgets; Live Activity + reminder; get-off alert; Siri + Control Center | iOS 2.0 |
| 15 | iOS 2.0 store text, screenshots, release | iOS 2.0 |
| 16 | Reddit drafts (harness session) | Each release |
| 17–20 | Android widget and test build; tile and shortcuts; foreground-service alerts; Play listing and launch | Android launch |

## Before the loop starts (decided 2026-12-01, D12)

- [x] Spec and plan approved by the owner.
- [x] Work branch `growth`, status `improving` in `repos.tsv`; plan path `dev/plan.md`.
- [x] Minimum iOS raised to 16.
- [x] Name `Where Is My Bus SG: Bus Timing`; Navigation (primary) and Travel (secondary) categories.
- [x] Version **2.0.0** for the iOS release.
- [x] Android application ID `com.mgblackwater.whereismybus` (used from Task 1; the iOS bundle ID stays `com.whereismybus.whereIsMyBus`).
- [ ] ⛔ HUMAN (before Task 17; start while iOS 2.0 is being built): create the new Google Play developer account.

## Global Constraints

- **Branches and PRs.** Work branch `growth`. Task branches `task/<N>-<slug>` are cut from `growth`, and PRs go into `growth`. Never push to or merge into `main`.
- **Working notes** live in `dev/`: `dev/plan.md`, `dev/spec.md`, `dev/progress.md`, and the store text in `dev/store/`. `docs/` is the public GitHub Pages site; change it only in Tasks 15 and 20.
- **Toolchain.**
  - The app's `pubspec.yaml` needs Dart `^3.11.1`, so use the Flutter on `PATH` (3.41.x stable), not `~/development/flutter-3.38.5`. Record this in `dev/progress.md`.
  - The Xcode tasks run on the Mac. CocoaPods changes are committed with their `Podfile.lock`.
- **Keep the existing names:** package `where_is_my_bus`, iOS bundle ID `com.whereismybus.whereIsMyBus`, App Group `group.com.whereismybus.whereIsMyBus`. Extension bundle IDs add `.BusWidget` (Tasks 11, 12, 14 share one extension).
- **Network hosts:** only `datamall2.mytransport.sg` (LTA) and the OneMap tile host confirmed in Task 9. No push server.
- **No tracking:** no analytics, ads, crash reporting or accounts.
- **Location:**
  - **While-in-use only**, never "Always". Never `ACCESS_BACKGROUND_LOCATION` on Android.
  - Background location updates happen only during a get-off alert started from the visible app, with the indicator shown.
  - No location is sent anywhere or kept after a trip.
- **The LTA key** comes only from `--dart-define=LTA_API_KEY`. The app copies it at runtime into App Group `UserDefaults` (iOS) or private `SharedPreferences` (Android) for native code. It is never committed or logged.
- **Hive migrations are backward compatible.** Every adapter change has a test reading v1 bytes.
- **Fixed numbers:**
  - stop refresh after 7 days;
  - stale greying after 90 s;
  - "Arr?" after 3 refreshes with under 50 m movement;
  - widget stale after 5 min;
  - rating prompt on the 5th day;
  - custom name max 30 characters;
  - search max 50 results;
  - alerts: at most 2, threshold 1/2/3/5/8 min (default 3), foreground poll 20 s, Live Activity `staleDate` 3 min after the last fetch, end 5 min after due or after 60 min;
  - get-off alert: fix every 15 s, warn one stop before and at 300 m, arrived at 50 m, "lost location" after 2 min, stop after 90 min;
  - map tile cache: 30 days.

  All of these live in `lib/core/constants.dart` (and are mirrored in Swift/Kotlin only where native code needs them, with a comment pointing back).
- **Strings.** User-facing strings stay in Dart (the app has no ARB setup); Swift strings sit in the extension's `Localizable.strings`, English only.
- **Commits and tests.** Use Conventional Commits. Every new screen gets a widget test for its main path. Swift logic gets XCTest cases and Kotlin logic gets JVM tests, where it can be pulled out of UI code.

## Review Focus

1. **Upgrading from v1.0 with saved favourites and a cached stop list.** Every favourite and quick action still works (Task 2 `v1 BusStop bytes still load`, Task 6 `v1 Favourite bytes still load`).
2. **LTA returns empty fields, `Monitored` missing, or lat/lng `"0"`.**
   - It is shown as scheduled or as no bus, never as live.
   - This holds in the app, the widgets, the Live Activity and the notifications (Task 4 `missing or zero fields are treated as scheduled`, Task 11 `Swift parser matches Dart rule`, Task 12 `scheduled time is labelled`).
3. **Nothing pretends to be fresh.**
   - With no network or LTA down, the app greys times with their age, and the widget shows "Tap ↻".
   - The Live Activity goes stale at 3 min, and reminders say "estimate from HH:MM" (Task 5; Task 10 `stale snapshot is flagged`; Task 12 `staleDate is 3 min after fetch`, `reminder text names the estimate time`).
4. **Alerts are stoppable and end themselves.**
   - Every Live Activity, reminder and get-off session can be stopped from the app and from its own UI, and ends on its own.
   - Force-quitting the app leaves no running location session.
   - Tests: Task 12 `activity ends 5 min after due and at 60 min`, Task 13 `alight tracker stops on arrival and on timeout`, plus checks on a real device.
5. **Location and key privacy.**
   - There is no "Always" location prompt anywhere (the Info.plist has no `NSLocationAlwaysAndWhenInUseUsageDescription`).
   - Background updates run only inside a get-off session.
   - The key appears in no committed file, log or screenshot.
   - Checked by `test/ios_plist_test.dart` (Task 13), `test/android_manifest_test.dart` (Tasks 1 and 19), and in review.

---

### Task 0: Set up the growth branch ✅

- [x] `git switch main && git pull --ff-only && git switch -c growth`.
- [x] Baseline: `./scripts/verify.sh where-is-my-bus --build`.
  - On 2026-12-01 it printed `VERIFY FAIL … format=FAIL`, with analyze, test and build all ok.
  - Run `dart format .` only, with no behaviour change, until it prints `VERIFY PASS`.
- [x] Add:
  - `dev/spec.md` and `dev/plan.md`, copied from the harness;
  - `dev/progress.md`, containing `# Progress` and the line `YYYY-MM-DD Task 0 growth branch set up (Flutter 3.41.x on PATH)`;
  - `.gitattributes` (`* text=auto eol=lf`, plus binary rules for images);
  - `.github/workflows/ci.yml`, as in [new-app-bootstrap.md](../../playbooks/new-app-bootstrap.md) step 6, on push and PR to `main` and `growth`, with the Flutter version pinned to the one on `PATH`.
- [x] Replace the boilerplate `README.md` with a short one: what the app is, how to run it with `--dart-define=LTA_API_KEY=…`, and store links.
- [x] Tick Task 0, commit `chore: set up growth branch, CI and dev notes`, and `git push -u origin growth`. Creating the work branch is the one allowed direct push.

### Task 1: Platform basics: iOS 16 minimum, quick-action icon, Android manifest fixes ✅

**Files:** `ios/Podfile`, `ios/Runner.xcodeproj` (deployment target), `android/app/src/main/AndroidManifest.xml`, `android/app/build.gradle.kts` (or `.gradle`), `android/app/src/main/res/drawable*/bus_icon.xml`, `ios/Runner/Assets.xcassets/bus_icon.imageset/`, `pubspec.yaml` (`flutter_launcher_icons` adaptive config), `assets/icon/foreground.png`, `assets/icon/monochrome.png`, `test/android_manifest_test.dart`

- [x] **Step 1: Failing test.** `test/android_manifest_test.dart` parses the main manifest and checks four things:
  - it has `android.permission.INTERNET`;
  - `android:label` is `Where Is My Bus SG`;
  - there is no `ACCESS_BACKGROUND_LOCATION`;
  - `android:enableOnBackInvokedCallback="true"` is set (predictive back);
  - `res/mipmap-anydpi-v26/ic_launcher.xml` exists.

  Run it and expect FAIL.
- [x] **Step 1b: iOS minimum.** If you approved it (spec §10.3), set `IPHONEOS_DEPLOYMENT_TARGET = 16.0` in the Runner target and the `Podfile` (`platform :ios, '16.0'`). Run `cd ios && pod install` on the Mac and commit `Podfile.lock`. Build with `flutter build ios --no-codesign --dart-define=LTA_API_KEY=dummy`. The Android fixes below are cheap and stop the Android project rotting, so they land now even though Android ships later.
- [x] **Step 2: Manifest and label.** Add the `INTERNET` permission, set the label, enable predictive back, and set `minSdk 24`.
- [x] **Step 3: Adaptive and themed icon.**
  - Cut the foreground from `assets/app_icon.png`; the safe zone is the centre 66 %.
  - Set `adaptive_icon_background` to the icon's background colour, and add `adaptive_icon_monochrome`.
  - Run `dart run flutter_launcher_icons`.
- [x] **Step 4: `bus_icon` on both platforms.**
  - Android: a vector drawable of a simple bus glyph, 24 dp.
  - iOS: a template image set (1x/2x/3x, or a single PDF with "Preserve Vector Data").
  - Quick actions already ask for `bus_icon`.
- [x] **Step 5: Release signing.** Read `android/key.properties` if it exists, otherwise use debug signing. Copy the pattern from `apps/clearscan/android/app/build.gradle*`.
- [x] **Step 6: Application ID.** Set `applicationId` (and `namespace` only if you chose to change it) to your choice. Move `MainActivity` to the matching package folder if the namespace changes.
- [x] **Step 7: Build and check.**
  - Run `flutter build appbundle --release --dart-define=LTA_API_KEY=dummy` and expect a successful build.
  - Run the test and expect PASS.
  - Run `./scripts/verify.sh where-is-my-bus --build`.
- [x] **Step 8: Commit** `fix(android): internet permission, label, adaptive icon, release signing`.

### Task 2: Stop data refresh, road names, routes and services cache ✅

**Files:**
- Modify: `lib/models/bus_stop.dart`, `lib/services/bus_stop_cache_service.dart`, `lib/services/lta_api_service.dart`, `lib/main.dart`
- Create: `lib/core/constants.dart`, `lib/models/bus_route_stop.dart`, `lib/models/bus_service.dart`, `lib/services/route_repository.dart`
- Test: `test/models/bus_stop_test.dart`, `test/services/bus_stop_cache_service_test.dart`, `test/services/route_repository_test.dart`, `test/services/lta_api_service_test.dart`

**Interfaces:**
- `BusStop` gains `final String roadName;` (default `''`).
  - `BusStopAdapter.read` reads 4 fields and then, `if (reader.availableBytes > 0)`, `roadName`.
  - `write` always writes 5 fields.
- `BusStopCacheService`:
  - gains `DateTime? get fetchedAt` (stored in a `meta` Hive box under `stops_fetched_at`);
  - `Future<void> loadStops({DateTime? now})` downloads when the box is empty, and otherwise refreshes in the background when `now - fetchedAt > kStopRefreshAge` (7 days);
  - gains `List<BusStop> get all`.
- `LtaApiService` gains:
  - `Future<List<BusRouteStop>> fetchAllBusRoutes()` (paged by 500, `/ltaodataservice/BusRoutes`);
  - `Future<List<BusService>> fetchAllBusServices()` (`/ltaodataservice/BusServices`).

  It keeps one shared `_fetchPaged` helper.
- `class BusRouteStop { String serviceNo, operator; int direction, stopSequence; String busStopCode; double distanceKm; String wdFirst, wdLast, satFirst, satLast, sunFirst, sunLast; /* 'HHmm' or '-' */ }`
- `class BusService { String serviceNo, operator, category; int direction; String originCode, destinationCode; }`
- `class RouteRepository`. Its data is stored in Hive boxes `routes` and `services`, with the same 7-day refresh as stops.
  - `Future<void> load({DateTime? now});`
  - `List<BusRouteStop> route(String serviceNo, int direction);` sorted by `stopSequence`.
  - `List<int> directions(String serviceNo);`
  - `Set<String> servicesAtStop(String busStopCode);`
  - `List<String> allServiceNos();` in natural order, so 2 < 10 < 10e < 961 < 961M < NR1.
  - `BusService? service(String serviceNo, int direction);`

Steps:
- [x] **Step 1: Failing tests.**
  - `v1 BusStop bytes still load with roadName ''` (write with a copy of the v1 adapter, read with the new one);
  - `refreshes when older than 7 days, not before`;
  - `failed refresh keeps the old list`;
  - `fetchAllBusRoutes pages until empty`;
  - `route() sorted by sequence`;
  - `allServiceNos natural order`;
  - `servicesAtStop`.
- [x] **Step 2: Run** the tests and expect FAIL.
- [x] **Step 3: Implement.** `RouteRepository.load()` runs after stops load, without blocking Home; it shows nothing in the UI if it fails.
- [x] **Step 4: Run** the tests and expect PASS. Then run verify.
- [x] **Step 5: Commit** `feat: weekly stop refresh, road names, routes and services cache`.

### Task 3: Search (F1) ✅

**Files:**
- Create: `lib/services/search_service.dart`, `lib/widgets/search_bar_field.dart`, `lib/screens/search_results.dart`, `lib/screens/service_stops_screen.dart` (the before-F5 list of stops served by a service, nearest first)
- Modify: `lib/screens/home_screen.dart`, `lib/main.dart`
- Test: `test/services/search_service_test.dart`, `test/screens/search_test.dart`

**Interfaces:**
- `class SearchResult { final SearchKind kind /* stop | service */; final BusStop? stop; final String? serviceNo; final double? distanceM; }`
- `class SearchService`:
  - `SearchService({required List<BusStop> Function() stops, required List<String> Function() services});`
  - `List<SearchResult> search(String query, {double? lat, double? lng});`
  - `static String normalise(String s);`: lowercase, expand the short forms in spec F1, strip punctuation.
- Recent searches: the Hive box `recent` holds the last 5 stop codes; `FavouritesService`-style CRUD in `lib/services/recent_service.dart`.

Steps:
- [x] **Step 1: Failing tests.**
  - `5-digit code exact match first, then prefix`;
  - `name words in any order`;
  - `"opp blk 123" matches "Opp Blk 123"`;
  - `"bt batok int" matches "Bt Batok Int"`;
  - `road name matches`;
  - `service "961" exact and "96" prefix lists services first when query is digits ≤ 4`;
  - `"961m" matches 961M`;
  - `blank or symbols returns []`;
  - `never more than 50`;
  - `sorted by distance when lat/lng given`.
- [x] **Step 2: Widget test.**
  - With location denied, typing `44229` shows the stop, and tapping it opens Stop Detail.
  - Tapping a service result opens `ServiceStopsScreen`.
- [x] **Step 3: Implement.**
  - The search field sits at the top of Home. While the query is non-empty, results replace the Favourites/Nearby sections.
  - Recent stops show when the field is focused and empty.
- [x] **Step 4: Location denied state.** The "Location off" message on Home now says "Search for a stop above, or turn on location."
- [x] **Step 5: Run** the tests and verify. **Commit** `feat: search stops, roads and bus services`.

### Task 4: Honest ETA rules (F2, logic) ✅

**Files:**
- Modify: `lib/models/bus_arrival.dart`
- Create: `lib/core/arrival_trust.dart`
- Test: `test/models/bus_arrival_test.dart`, `test/core/arrival_trust_test.dart`

**Interfaces:**
- `ArrivalInfo` gains:
  - `bool monitored` (from `Monitored == 1`);
  - `double? lat, lng` (null when missing, empty or `0`);
  - `bool wheelchair` (from `Feature == 'WAB'`).
- Getter: `bool get isLive => monitored && lat != null`.
- In `arrival_trust.dart`:
  - `enum ArrivalTrust { live, scheduled, stuck }`
  - `class StuckTracker { void observe(String busStopCode, String serviceNo, ArrivalInfo first, DateTime now); ArrivalTrust trustOf(String busStopCode, String serviceNo, ArrivalInfo info, DateTime now); }`
    - It marks `stuck` when the first bus has been ≤ 1 min for `kStuckRefreshes` (3) observations in a row and has moved < `kStuckDistanceM` (50 m).
    - It resets when the estimate moves out by more than 2 min.
  - `String ageLabel(Duration d)`: `"Updated 12 s ago"`, `"Updated 2 min ago"`.
  - `bool isStale(DateTime fetchedAt, DateTime now)`: more than `kStaleAfter` (90 s).

Steps:
- [x] **Step 1: Failing tests.**
  - `Monitored 1 with lat/lng is live`;
  - `Monitored 0 is scheduled`;
  - `missing or zero fields are treated as scheduled`;
  - `WAB sets wheelchair`;
  - `stuck after 3 observations with no movement`;
  - `not stuck if bus moved 60 m`;
  - `reset when estimate jumps out`;
  - `ageLabel`;
  - `isStale boundary at 90 s`.
- [x] **Step 2: Run** the tests and expect FAIL. **Step 3: Implement.** **Step 4: Run** the tests and expect PASS.
- [x] **Step 5: Commit** `feat: live vs scheduled and stuck-arrival rules`.

### Task 5: Honest ETA UI (F2) and wheelchair marker ✅

**Files:**
- Modify: `lib/widgets/arrival_time_text.dart`, `lib/widgets/bus_arrival_tile.dart`, `lib/widgets/favourite_tile.dart`, `lib/providers/home_provider.dart`, `lib/providers/stop_detail_provider.dart`, `lib/screens/stop_detail_screen.dart`
- Create: `lib/widgets/updated_ago.dart`, `lib/widgets/why_wrong_sheet.dart`
- Test: `test/widgets/arrival_time_text_test.dart`, `test/screens/stop_detail_test.dart`

Steps:
- [x] **Step 1: Failing widget tests.**
  - `scheduled time shows "sched" and has semantics label containing "scheduled"`;
  - `stuck first bus shows "Arr?"`;
  - `refresh failure keeps old times and greys after 90 s` (fake clock and fake API);
  - `"Why might this be wrong?" opens the sheet`;
  - `wheelchair icon shown for WAB`.
- [x] **Step 2: Implement.**
  - Providers keep `fetchedAt` and the last good result per stop, and own one `StuckTracker`.
  - Home and Stop Detail show `UpdatedAgo`, which ticks every second and doesn't rebuild the list.
  - The first-time "sched" hint is a `SnackBar`, shown once (a Hive `meta` flag).
- [x] **Step 3: Run** the tests and verify. **Commit** `feat: show live vs scheduled, data age and stuck arrivals`.

### Task 6: Favourite names, reorder and groups (F3) ✅

**Files:**
- Modify: `lib/models/favourite.dart`, `lib/services/favourites_service.dart`, `lib/widgets/favourite_tile.dart`, `lib/screens/home_screen.dart`, `lib/app.dart`
- Create: `lib/widgets/rename_dialog.dart`
- Test: `test/models/favourite_test.dart`, `test/services/favourites_service_test.dart`, `test/screens/home_favourites_test.dart`

**Interfaces:**
- `Favourite` gains `String? customName`, `FavGroup? group` (`enum FavGroup { goingOut, comingBack }`), and the getter `String get displayName => customName?.trim().isNotEmpty == true ? customName! : stopDescription`.
- The adapter reads 4 fields and then the optional 2 (`availableBytes`).
- `FavouritesService` gains:
  - `rename(String key, String? name)` (trimmed, at most 30 characters);
  - `reorder(int oldIndex, int newIndex)`;
  - `setGroup(String key, FavGroup?)`;
  - `List<Favourite> ordered({required DateTime now, required bool grouping})`: the group that fits the time of day first.

Steps:
- [x] **Step 1: Failing tests.**
  - `v1 Favourite bytes still load`;
  - `rename trims and caps at 30`;
  - `empty name restores stop name`;
  - `reorder persists sortOrder`;
  - `08:00 shows goingOut first, 18:00 comingBack first`;
  - `grouping off keeps manual order`;
  - `quick action title uses displayName`.
- [x] **Step 2: Implement.**
  - Long-press a favourite to open a sheet with **Rename · Group · Remove**.
  - **Edit** on the Favourites header turns on a `ReorderableListView`.
  - The grouping toggle sits in the section header.
  - Quick actions read `displayName`.
- [x] **Step 3: Run** the tests and verify. **Commit** `feat: rename, reorder and group favourites`.

### Task 7: Polish (F6): Material You, dark mode, large text, onboarding, About, rating prompt ✅

**Files:**
- Modify: `lib/app.dart`, `ios/Runner/Info.plist` (location text), `pubspec.yaml`
- Create: `lib/core/theme.dart`, `lib/screens/onboarding_screen.dart`, `lib/screens/about_screen.dart`, `lib/services/review_prompt_service.dart`
- Test: `test/screens/onboarding_test.dart`, `test/screens/about_test.dart`, `test/services/review_prompt_service_test.dart`, `test/screens/large_text_test.dart`

Steps:
- [x] **Step 1: Failing tests.**
  - `onboarding shows once, then Home`;
  - `"Search instead" skips the location prompt`;
  - `About shows LTA and OneMap attributions, "Not an LTA app" and the privacy link`;
  - `review prompt asks on 5th distinct day with live times, once per version, not after an error` (fake `InAppReview` behind a small interface);
  - `Home, Stop Detail and Search render at textScaler 2.0 without overflow`.
- [x] **Step 2: Implement.**
  - Theme: `dynamic_color` (Material You) on Android 12+, otherwise light and dark `ThemeData` from one seed, plus `ThemeMode.system`. Add `PlatformFeatures` in `lib/core/platform_features.dart`, with a test override. It has flags for `widget`, `liveActivity`, `alerts`, `alightAlert`, `siri`, `pinShortcut`, `qsTile` and `map`; each flag is true only where that feature has shipped on the current platform. At first only `map` is true; later tasks turn the others on.
  - Onboarding: the four cards from spec F6.
  - About: the version from `package_info_plus`, `mailto:` (feedback address: `HUMAN:` confirm which address, and use a placeholder constant until then), and the privacy URL.
  - The Info.plist location text is exactly the spec F6 text.
- [x] **Step 3: Run** the tests and verify. **Commit** `feat: dark mode, onboarding, about and rating prompt`.
- [ ] HUMAN (issue #7): feedback address and App Store ID for `lib/core/constants.dart`; needed before Task 15.

### Task 8: Route view and first/last bus (F8) ✅

**Files:**
- Create: `lib/screens/route_screen.dart`, `lib/core/last_bus.dart`
- Modify: `lib/screens/search_results.dart` (a service result opens Route, replacing `ServiceStopsScreen`), `lib/widgets/bus_arrival_tile.dart` (⋯ → Route), `lib/widgets/favourite_tile.dart` (the "Last bus soon" chip)
- Test: `test/core/last_bus_test.dart`, `test/screens/route_screen_test.dart`

**Interfaces:**
- `DayType dayTypeOf(DateTime sgNow)` (`weekday`, `saturday`, `sunday`). Public holidays are treated as Sunday only if a holiday list is added later; for now it is noted in the code as a known gap.
- `DateTime? lastBusToday(BusRouteStop r, DateTime sgNow)` handles `'-'` and after-midnight times (e.g. `0030` belongs to the service day that started the day before).
- `bool lastBusSoon(BusRouteStop r, DateTime sgNow)`: within 30 min.

Steps:
- [x] **Step 1: Failing tests.**
  - `0030 last bus counts as the same service day`;
  - `'-' means no service`;
  - `Saturday uses SAT columns`;
  - `chip shows at 23:10 when last bus is 23:35`;
  - `route shows both directions with the origin stop highlighted`.
- [x] **Step 2: Implement.**
  - Direction tabs, a stop list with first and last bus for today's day type, and an expandable row for the other day types.
  - The header shows the operator and category.
  - Each stop row has a ⋯ menu with **Open stop** and, where `PlatformFeatures.alightAlert` is true, **Get-off alert here** (wired in Task 13 for iOS and Task 19 for Android; hidden until then).
  - Add `ServiceStopsScreen`'s callers to Route and delete `ServiceStopsScreen`.
- [x] **Step 3: Run** the tests and verify. **Commit** `feat: route view with first and last bus`.


### Task 9: Map (F9) ✅

**Files:**
- Create: `lib/screens/map_tab.dart`, `lib/widgets/route_map.dart`, `lib/services/tile_config.dart`
- Modify: `lib/screens/home_screen.dart` (List | Map toggle), `lib/screens/route_screen.dart` (map toggle), About (attribution)
- Tests: `test/screens/map_tab_test.dart`, `test/widgets/route_map_test.dart`

Steps:
- [x] **Step 0: Check terms first.**
  - Read OneMap's current terms for basemap tiles: the URL pattern, whether a token is needed, the attribution text and usage limits. Record them in `dev/progress.md`.
  - If tiles need a token tied to an account, stop: mark a `HUMAN:` step (you register) and open a `needs-human` issue. Ship iOS 2.0 without the map, behind `PlatformFeatures.map = false`.
- [x] **Step 1: Failing widget tests** (tiles stubbed with a blank tile provider, no network):
  - `nearby map shows a marker per stop within 500 m`;
  - `tapping a marker opens Stop Detail`;
  - `route map shows stops in order and only live buses`;
  - `attribution is visible`.
- [x] **Step 2: Implement.**
  - `flutter_map` with the OneMap layer and attribution.
  - A disk tile cache with a 30-day expiry.
  - Bus markers labelled with minutes, refreshed with Stop Detail's 30 s cycle.
  - The caption: "Line joins stops; not the exact road."
- [x] **Step 3: Run** the tests and verify. **Commit** `feat: map of nearby stops and live buses`.
- [ ] HUMAN (issue #10): register as a OneMap developer (terms ask app builders to), or tell the loop to turn the map off. Needed before Task 15.

### Task 10: Widget snapshot (F7, Dart side) ✅

**Files:**
- Create: `lib/services/widget_service.dart`, `lib/core/widget_snapshot.dart`
- Modify: `lib/app.dart`, `lib/providers/home_provider.dart`, `pubspec.yaml` (`home_widget`)
- Test: `test/core/widget_snapshot_test.dart`, `test/services/widget_service_test.dart`

**Interfaces:**
- `class WidgetRow { String busStopCode, serviceNo, title /* displayName */; List<int?> minutes /* next 2 */; List<bool> live; }`
- `class WidgetSnapshot { DateTime fetchedAt; List<WidgetRow> rows /* ≤ 4, favourite order */; String toJson(); static WidgetSnapshot fromJson(String); bool isStale(DateTime now) /* > kWidgetStaleAfter (5 min) */; }`
- `class WidgetService`:
  - `WidgetService(HomeWidgetBridge bridge)`: a small interface over `home_widget`, faked in tests;
  - `Future<void> publish(WidgetSnapshot)`;
  - `Future<void> publishConfig({required String apiKey, required List<Favourite> favs})` writes the key and the favourites list for the native fetchers.
- Deep link: `whereismybus://stop/<code>` opens Stop Detail. Wire it through `HomeWidget.widgetClicked` and the quick-actions navigator.

Steps:
- [x] **Step 1: Failing tests.**
  - `snapshot round-trips JSON`;
  - `stale snapshot is flagged`;
  - `rows follow favourite order and cap at 4`;
  - `publish called after each favourites refresh and on favourites change`;
  - `deep link opens Stop Detail`.
- [x] **Step 2: Implement.** Call `publish` after each successful favourites refresh and when favourites change.
- [x] **Step 3: Run** the tests and verify. **Commit** `feat: widget snapshot and deep links`.


### Task 11: iOS widgets: Home Screen, Lock Screen, StandBy (F7) ✅

**Files:** `ios/BusWidget/` (a new Widget Extension target: `BusWidget.swift`, `Provider.swift`, `LtaClient.swift`, `RefreshIntent.swift`, `Info.plist`), App Group entitlements for `Runner` and `BusWidget` (`group.com.whereismybus.whereIsMyBus`), `ios/Runner.xcodeproj`

Steps:
- [x] **Step 1: Add the extension target** (iOS 16 minimum, the same as the app).
  - Families: `systemSmall` (also used in StandBy), `systemMedium`, `systemLarge`, `accessoryRectangular`, `accessoryInline`.
  - The same `LtaClient.swift` and `SnapshotParser.swift` sit in a small shared Swift folder `ios/Shared/`. Tasks 12 and 14 reuse them.
  - Light and dark.
- [x] **Step 2: Data flow.**
  - The timeline provider reads the snapshot from App Group `UserDefaults`, and asks for a new timeline every 15 min.
  - On reload it calls `LtaClient` (`URLSession`, the same endpoint and `Monitored` rule as Dart) for the saved favourites.
  - If the fetch fails, it keeps the old snapshot.
- [x] **Step 3: Tap to refresh.** On iOS 17+, `RefreshIntent: AppIntent` fetches and reloads the timeline. On iOS 16 and older, the button deep-links into the app.
- [x] **Step 4: Stale and empty states.**
  - Stale (> 5 min) greys the times and shows "Tap ↻ for live times".
  - With no favourites, it shows "Save a bus in the app".
- [x] **Step 5: Tests.** A unit test target `BusWidgetTests` for the JSON parser and the `Monitored` rule, if the scheme can run it in CI. This task runs on the Mac; note `Mac only` in `dev/progress.md`.
- [x] **Step 6: Build.** Run `flutter build ios --no-codesign --dart-define=LTA_API_KEY=dummy` on the Mac, plus verify.
- [x] **Step 7: Turn it on.** Set `PlatformFeatures.widget = true` on iOS. Onboarding card 3 links to Apple's "add a widget" steps.
- [x] **Step 8: Commit** `feat(ios): home and lock screen widgets`.
- [ ] ⛔ HUMAN (issue #13): add the App Group to both App IDs in the Apple developer portal and regenerate profiles. Then check the widget on a real iPhone over a morning commute.

### Task 12: Live Activity and arrival reminder (F5) ✅

**Files:**
- Dart: `lib/core/alert_rules.dart`, `lib/services/arrival_alert_service.dart`, `lib/services/live_activity_bridge.dart` (an interface over `live_activities`, with a fake), `lib/services/reminder_scheduler.dart` (an interface over `flutter_local_notifications`, with a fake), `lib/widgets/alert_sheet.dart`, `lib/services/background_refresh.dart`
- iOS: `ios/BusWidget/BusLiveActivity.swift` (the ActivityKit UI for the Lock Screen, Dynamic Island compact, minimal and expanded), `ios/Shared/BusActivityAttributes.swift`; `Info.plist` `NSSupportsLiveActivities = YES`; `BGTaskSchedulerPermittedIdentifiers` with `sg.whereismybus.refresh`; background mode `fetch`
- Tests: `test/core/alert_rules_test.dart`, `test/services/arrival_alert_service_test.dart`, `test/widgets/alert_sheet_test.dart`, `ios/BusWidgetTests/ActivityStateTests.swift`

**Interfaces:**
- `class AlertRequest { String id, busStopCode, serviceNo, title; int thresholdMin; DateTime startedAt; }`
- `enum AlertPhase { watching, due, arrived, failing, expired }`
- `class AlertRules`, pure and shared later with Android:
  - `AlertPhase phase(AlertRequest r, ArrivalInfo? next, {required DateTime now, required DateTime? lastOk});`
  - `DateTime? reminderAt(AlertRequest r, ArrivalInfo next);`, which is `estimatedArrival - thresholdMin`, or null if that time has already passed;
  - `String reminderText(AlertRequest r, ArrivalInfo next, DateTime fetchedAt);`, which includes "estimate from HH:MM" and "scheduled" when `!next.isLive`;
  - `DateTime staleDate(DateTime fetchedAt)`, which is `fetchedAt + 3 min`;
  - `DateTime endAt(AlertRequest r, ArrivalInfo? next)`, the earlier of due + 5 min and `startedAt` + 60 min.
- `class ArrivalAlertService`:
  - `Future<bool> start(AlertRequest)`: asks for notification permission, refuses a 3rd alert, starts the activity, and schedules the reminder;
  - `Future<void> onFetch(String id, List<BusArrival> data, DateTime now)`: updates the activity and re-schedules the reminder;
  - `Future<void> stop(String id)`;
  - `Stream<List<AlertRequest>> active`.

Steps:
- [x] **Step 1: Failing Dart tests.**
  - `reminderAt is ETA minus threshold`;
  - `no reminder if already inside threshold, notify now instead`;
  - `reminder text names the estimate time`;
  - `scheduled time is labelled`;
  - `staleDate is 3 min after fetch`;
  - `activity ends 5 min after due and at 60 min`;
  - `third alert refused`;
  - `onFetch re-schedules reminder to new ETA`;
  - `permission denied returns false and explains`.
- [x] **Step 2: Implement the Dart side.**
  - A 🔔 on each bus row in Stop Detail and on each favourite opens `AlertSheet` (threshold chips + **Start**).
  - Active alerts show as a chip on Home, and tapping one stops it.
  - While the app is open, Stop Detail's existing 30 s refresh plus a 20 s alert timer call `onFetch`.
- [x] **Step 3: Live Activity UI (Swift).**
  - It shows the service, the stop or custom name, and a countdown with `Text(timerInterval: now...eta, countsDown: true)`.
  - Below it: the "live"/"sched" mark and "estimate from 08:12".
  - In the stale state it shows "Tap for live time".
  - Tapping it deep-links to `whereismybus://stop/<code>`.
  - XCTest checks the state-to-text mapping.
- [x] **Step 4: Background refresh.**
  - Register `BGAppRefreshTask` `sg.whereismybus.refresh` (earliest begin 5 min) only while an alert is active.
  - When it runs, fetch, then call `onFetch`, then schedule the next one.
  - Document in `dev/progress.md` that iOS decides when it runs. The design does not depend on it running.
- [x] **Step 5: Turn it on.** Set `PlatformFeatures.liveActivity = true` and `alerts = true` on iOS. Build on the Mac, and verify.
- [x] **Step 6: Commit** `feat(ios): live activity countdown and arrival reminders`.
- [ ] ⛔ HUMAN (issue #15): on a real iPhone, start a reminder, lock the phone, and check three things: the countdown ticks, the reminder fires, and the activity ends itself.

### Task 13: Get-off (alight) alert (F10, iOS) ✅

**Files:**
- Dart: `lib/core/alight_tracker.dart`, `lib/services/alight_alert_service.dart`, `lib/services/location_session.dart` (an interface: start/stop the background position stream, with a fake)
- Modify: `lib/screens/route_screen.dart` (enable **Get-off alert here** where `PlatformFeatures.alightAlert` is true), `lib/services/arrival_alert_service.dart` (the Live Activity shows "3 stops to …")
- iOS: `Info.plist` `UIBackgroundModes` add `location`; `NSLocationWhenInUseUsageDescription` mentions get-off alerts
- Tests: `test/core/alight_tracker_test.dart`, `test/services/alight_alert_service_test.dart`, `test/ios_plist_test.dart`

**Interfaces:**
- `class AlightTracker`:
  - `AlightTracker({required List<BusRouteStop> route, required String destinationCode, required List<BusStop> stops});`
  - `AlightState update(LatLng position, DateTime now)`. `AlightState` holds: `stopsLeft`, `distanceToDestinationM`, and a `phase`, one of:
    - `riding`;
    - `oneStopBefore`;
    - `arriving` (≤ 300 m);
    - `arrived` (≤ 50 m, or past the destination);
    - `lostFix` (no update for 2 min);
    - `expired` (90 min).
  - **Matching:** the nearest route stop **at or after** the last matched stop. It never goes backwards, so a parallel road or a loop service doesn't confuse it.

- `class AlightAlertService`:
  - `Future<bool> start({required String serviceNo, required int direction, required String destinationCode})`: only from a visible screen, and only after while-in-use permission;
  - `Future<void> stop()`;
  - `Stream<AlightState> state`.

Steps:
- [x] **Step 1: Failing tests,** with recorded coordinate tracks along a real route (from `BusRoutes` plus stop lat/lng, stored as fixtures):
  - `counts down stops along the route`;
  - `warns one stop before`;
  - `arriving at 300 m`;
  - `does not go backwards on a loop service`;
  - `lostFix after 2 min without updates`;
  - `alight tracker stops on arrival and on timeout`;
  - plist: `has location background mode, has no Always usage string`.
- [x] **Step 2: Implement the background location session.**
  - Use `geolocator` with `AppleSettings(allowBackgroundLocationUpdates: true, showBackgroundLocationIndicator: true, pauseLocationUpdatesAutomatically: false, activityType: ActivityType.otherNavigation, distanceFilter: 25)`.
  - On iOS 17+, also hold a `CLBackgroundActivitySession` through a small method channel. If the plugin's own handling is enough, note that in `dev/progress.md`.
- [x] **Step 3: Alerts.**
  - Local notifications (time-sensitive) and vibration at `oneStopBefore` and `arriving`.
  - The Live Activity shows the stops left.
  - The session stops itself at `arrived` or `expired`, and on **Stop**.
- [x] **Step 4: Reuse the session for arrival times.** While a get-off session is running, it may also refresh any active arrival Live Activity, which is free extra background time.
- [x] **Step 5: App Review note.** Write `dev/store/review-notes.md`: why background location is used, and that it only runs during a user-started trip. Turn on `PlatformFeatures.alightAlert` on iOS.
- [x] **Step 6: Run** the tests, build on the Mac, and verify. **Commit** `feat(ios): get-off alerts`.
- [ ] ⛔ HUMAN (issue #17): ride one real trip with the alert on, with the phone locked.

### Task 14: Siri, App Shortcuts and the Control Center control (F4) ✅

**Files:**
- iOS:
  - `ios/BusWidget/NextBusIntent.swift` (`AppIntent` returning a dialog and a snippet view);
  - `ios/Shared/FavouriteEntity.swift` (`AppEntity` + `EntityQuery` reading favourites from the App Group);
  - `ios/BusWidget/NextBusControl.swift` (`ControlWidgetButton`, iOS 18, `@available`-gated);
  - `ios/Runner/AppShortcuts.swift` (an `AppShortcutsProvider` with phrases such as "When's my bus in \(.applicationName)" and "Next \(\.$favourite) in \(.applicationName)");
  - `StartAlertIntent.swift` (opens the app at the alert sheet; starting a Live Activity needs the app in the foreground).
- Dart: `lib/services/widget_service.dart` also writes the favourites list for `FavouriteEntity`.
- Tests: `ios/BusWidgetTests/NextBusIntentTests.swift` (dialog text from a fake `LtaClient`: live, scheduled, no bus, failure).

Steps:
- [x] **Step 1: Failing XCTests.**
  - `"961 at Bt Batok Int: 4 minutes, live"`;
  - `scheduled says "scheduled"`;
  - `no service says "No 961 bus is due"`;
  - `network failure says "Couldn't get live times"`.
- [x] **Step 2: Intents.** Implement the intents, the entity and the shortcuts provider. The intents run in the extension, using `ios/Shared/LtaClient.swift`.
- [x] **Step 3: Control Center control.**
  - Opens the chosen favourite's stop via `OpenURLIntent`.
  - Its configuration picks a favourite (default: the first).
- [x] **Step 4: Settings screen.** Add a settings screen (`lib/screens/settings_screen.dart`) with:
  - the Control Center favourite;
  - a link to the Shortcuts app;
  - the onboarding again;
  - About.
- [x] **Step 5: Turn it on.** Set `PlatformFeatures.siri = true` on iOS. Build on the Mac, and verify. **Commit** `feat(ios): Siri shortcuts and Control Center control`.
- [ ] ⛔ HUMAN (issue #19): try "Hey Siri, when's my bus in Where Is My Bus" on your iPhone, and add the control to Control Center and the Lock Screen.

### Task 15: iOS 2.0 store text, screenshots and release readiness ✅

**Files:**
- Create: `dev/store/app-store.md` (name, subtitle, keywords, promotional text, description, What's New, category, App Privacy answers), `dev/store/outreach.md`, `test/store/listing_lengths_test.dart`, `test/store/screenshots_test.dart`, `test/store/fakes.dart`
- Output: `dev/store/screenshots/{ios-6.9,ipad-13}/0N-*.png`
- Modify: `pubspec.yaml` (`2.0.0+<next build>`, or `1.1.0` if you chose that), `docs/privacy/index.html`, `docs/index.html` (new), `dev/release-notes-2.0.0.md`

Steps:
- [x] **Step 1: Store text.** Write it from spec §5. Every feature named must exist on `growth`.
- [x] **Step 2: Length test.** It checks:
  - name ≤ 30, subtitle ≤ 30;
  - keywords ≤ 100, with no spaces after commas and no words repeated from the name;
  - promotional ≤ 170, description ≤ 4000.
- [x] **Step 3: Screenshots.** Build the eight frames in spec §5 as golden-style tests, with fake data and no network.
  - The Lock Screen, Live Activity and widget frames are drawn mock-ups made from the same snapshot data and text functions as the real widgets.
  - Check them by eye: no real location, key or personal data.
- [x] **Step 4: Privacy page.** Update it for search, widgets, the map and OneMap. It must also say that get-off alerts use location in the background only during a trip you start, and that nothing leaves the phone. Add a date.
- [x] **Step 5: Landing page.** Add a one-page landing site: the one line, the App Store badge, three screenshots and the privacy link.
- [x] **Step 6: Review notes.** Check that `dev/store/review-notes.md` (from Task 13) explains the background location mode and the Live Activity.
- [x] **Step 7: Verify and upload.** (Verify and build done; the TestFlight upload is blocked on the upload tool's Flutter 3.38.5 pin, see issue #21.)
  - `./scripts/verify.sh where-is-my-bus --build` prints `VERIFY PASS`.
  - `flutter build ios --no-codesign` succeeds on the Mac.
  - `scripts/upload-test-build.sh where-is-my-bus ios` as a dry run, then with `--upload` to TestFlight if your keys are there (D11).
- [x] **Step 8: Search ranks.** Re-run the search-rank table in the research note (§1.3) as a "before" baseline. Record it in `dev/progress.md`.
- [x] **Step 9: Commit** `chore: iOS 2.0.0 store text, screenshots and readiness`.
- [ ] ⛔ HUMAN (issue #21): the loop opens a `needs-human` issue **iOS 2.0** for you. It lists:
  1. add the App Group to the App IDs and regenerate profiles, if not done in Task 11;
  2. a TestFlight check on your iPhone covering widgets, the Live Activity, a reminder, one get-off trip, Siri and the Control Center control;
  3. in App Store Connect, update the name, subtitle, keywords, category, description, promotional text and screenshots from `dev/store/`;
  4. paste the review notes;
  5. App Privacy stays "Data Not Collected";
  6. submit;
  7. after release, merge `growth` into `main` yourself (or tag the release commit);
  8. tell a harness session to ready R1–R3 (Task 16).

### Task 16 (harness session, not the app loop): Reddit drafts and subreddit notes

The app loop never writes to the harness. A harness session does this on its own branch and PR (`task/where-is-my-bus-reddit`). Run it when Task 15 is done, so R1–R3 and R6 are ready for iOS 2.0. Add R4 and R5 when Android reaches Tasks 17 and 20.

- [ ] Create `ops/reddit/subreddits/singapore.yaml`, `asksingapore.yaml`, `androidapps.yaml` and `flutterdev.yaml`, following the dashboard's `Subreddit` schema.
  - Set `self_promo: no`, `cooldown_days: 30`, and `rules_note: "Unchecked. Read the sidebar and change self_promo before approving."`.
- [ ] Draft R1–R6 from spec §7 as `ops/reddit/posts/<date>-where-is-my-bus-<sub>-<slug>.md`, each with `status: draft`.
  - R4 has `tester_link: ""` (you fill it in).
  - Every post discloses that you made the app.
- [ ] Run `cd dashboard && npm test` to check the files parse. Open the harness PR. Never approve or post (D11).

### Task 17: Android widget, and the Android test build ✅

**Files:**
- Kotlin, under `android/app/src/main/kotlin/.../`: `BusWidgetProvider.kt`, `LtaClient.kt`, `SnapshotParser.kt`, `WidgetRefreshWorker.kt`
- `res/layout/bus_widget_*.xml` (or Glance), `res/xml/bus_widget_info.xml`, the `AndroidManifest.xml` receiver
- Tests: `android/app/src/test/kotlin/.../SnapshotParserTest.kt`, `LtaClientParseTest.kt`

Steps:
- [x] **Step 1: JVM tests first.**
  - `SnapshotParser` reads the Dart `WidgetSnapshot` JSON.
  - `LtaClient` parsing follows the same `Monitored` and zero-lat/lng rule as Dart (Task 4), against a recorded JSON sample in `test/resources`.
  - Run `cd android && ./gradlew testDebugUnitTest` and expect FAIL.
- [x] **Step 2: Provider.**
  - Sizes 2×2 (1 favourite), 4×2 (2) and 4×4 (4), resizable, with a preview image and a description.
  - Dark mode, and Material You colours on Android 12+.
  - Rows deep-link to `whereismybus://stop/<code>`.
- [x] **Step 3: Refresh.**
  - The ↻ button sends a broadcast that queues a `OneTimeWorkRequest` calling `LtaClient` with the key and favourites from `SharedPreferences`.
  - A `PeriodicWorkRequest` runs every 15 min with the constraint "network connected". It is enqueued when the first widget is added and cancelled when the last is removed.
  - If a fetch fails, the old snapshot stays.
- [x] **Step 4: Stale and empty states.**
  - Older than 5 min: the times grey out, and the widget shows "Tap ↻ for live times".
  - No favourites: "Save a bus in the app".
- [x] **Step 5: CI.** Add `./gradlew testDebugUnitTest` to `.github/workflows/ci.yml`.
- [x] **Step 6: Build.** Run `flutter build appbundle --release --dart-define=LTA_API_KEY=dummy` and verify.
- [x] **Step 7: Commit** `feat(android): home-screen widget`.
- [x] **Step 8: Android test build.** (Notes, tester guide and dry run done; the upload waits for the Play account, keys and the upload tool's Flutter pin, issue #23.) This build starts the Play closed test.
  - Use the current shared version with the next build number.
  - Write `dev/release-notes-android-beta.md`: under 500 characters, saying what to test (search, live vs scheduled, the widget, the route view, the map).
  - Write `dev/store/tester-guide.md`: how to join, what to try, and how to send feedback.
  - Run `scripts/upload-test-build.sh where-is-my-bus android` as a dry run, then with `--upload` to **internal testing only**, if your Play account and keys exist (D11).
  - Open a `needs-human` issue **Start Play closed test**: promote the build to closed testing, add the testers' email list or Google Group, and post the R4 Reddit draft.
  - Commit `chore: Android test build`.
- [ ] ⛔ HUMAN (issue #23): check the widget on a real Android phone, with battery saver on and off.

### Task 18: Android quick access: pinned shortcut and quick-settings tile (F4) ✅

**Files:**
- Kotlin: `ShortcutsChannel.kt` (method channel `whereismybus/shortcuts`), `NextBusTileService.kt` (`TileService`)
- Dart: `lib/services/android_shortcuts.dart`
- Settings: `lib/screens/settings_screen.dart` (from Task 14; add the tile favourite on Android)
- Tests: `test/services/android_shortcuts_test.dart`, `test/screens/settings_test.dart`, `android/app/src/test/kotlin/.../TileTextTest.kt`

Steps:
- [x] **Step 1: Failing tests.**
  - `pin request sends code, title and service on Android`;
  - `pin hidden when PlatformFeatures.pinShortcut is false`;
  - `settings saves tile favourite`;
  - JVM test `tile subtitle shows "961 · 4 min (2 min ago)" and "Open app" when no data`.
- [x] **Step 2: Pinned shortcut.**
  - The favourite's long-press sheet gains **Add to home screen**.
  - It calls `ShortcutManagerCompat.requestPinShortcut` with the bus icon, the label `961 · <displayName>` (shortened to fit), and the intent `whereismybus://stop/<code>`.
  - If the launcher does not support pinning, show "Your home screen doesn't support pinned shortcuts."
- [x] **Step 3: Quick-settings tile.**
  - The tile is "Next bus". Its subtitle comes from the widget snapshot for the chosen favourite (default: the first).
  - Tapping it collapses the shade and opens that stop (`startActivityAndCollapse` with a `PendingIntent` on API 34+).
  - `onStartListening` queues a one-off widget refresh, so the subtitle updates when the shade opens.
- [x] **Step 4: Run** the tests and verify. **Commit** `feat(android): pinned shortcuts and quick-settings tile`.

### Task 19: Android alerts: arrival and get-off as foreground services ✅

> `AlertRules` (with its tests) and the alert sheet already exist from Task 12. This task adds the Android foreground task that polls every 20 s, the notifications, and the manifest. Keep `AlertRules` shared; don't fork it.

**Files:**
- Dart: `lib/core/alert_rules.dart`, `lib/services/arrival_alert_service.dart`, `lib/services/alert_notifier.dart` (wraps `flutter_local_notifications`), `lib/widgets/alert_sheet.dart`, the foreground-task entry point in `lib/alerts/alert_task.dart`
- Android: manifest service declaration with `android:foregroundServiceType`, notification channels
- Tests: `test/core/alert_rules_test.dart`, `test/services/arrival_alert_service_test.dart`, `test/widgets/alert_sheet_test.dart`, `test/android_manifest_test.dart` (extended)

**Interfaces:**
- `class AlertRequest { String busStopCode, serviceNo, title; int thresholdMin /* 1,2,3,5,8 */; DateTime startedAt; }`
- `enum AlertPhase { watching, due, arrived, failing, expired }`
- `class AlertRules`:
  - `AlertPhase phase(AlertRequest r, ArrivalInfo? next, {required DateTime now, required DateTime? lastOk})`;
  - `String notificationText(AlertRequest r, ArrivalInfo? next, AlertPhase p)`. It is pure, and it includes "scheduled" when `!next.isLive`.
  - **Rules:**
    - due when minutes ≤ threshold;
    - arrived when the first bus has passed (its estimate is gone or the next bus has become the first);
    - failing when there has been no successful fetch for 2 min;
    - expired after 60 min, or 5 min after arrived.
- `class ArrivalAlertService`:
  - `Future<bool> start(AlertRequest)`: asks for notification permission first, and refuses a 3rd alert;
  - `Future<void> stop(String id)`;
  - `Stream<List<AlertRequest>> active`.

  The foreground task polls `LtaApiService.fetchBusArrivals(code, serviceNo:)` every 20 s and updates one notification per alert.

Steps:
- [x] **Step 1: Failing tests.**
  - `due at threshold`;
  - `scheduled time is labelled in the notification`;
  - `refresh failures for 2 min show warning`;
  - `arrived when first bus passes`;
  - `alert stops after 60 min`;
  - `third alert refused`;
  - `permission denied: start returns false and explains`;
  - manifest: `foreground service types declared; no ACCESS_BACKGROUND_LOCATION`.
- [x] **Step 2: Implement.**
  - A 🔔 on each bus row in Stop Detail and on each favourite (Android only) opens `AlertSheet` (threshold chips + **Start**).
  - Active alerts show as a chip on Home ("Watching 961 · 6 min"), and tapping the chip stops the alert.
- [x] **Step 3: Notification.**
  - Two channels: "Bus alerts" (high importance, sound and vibration, used for the `due` alert) and "Watching" (low, the ongoing notification).
  - Actions: **Stop** and **Open**.
  - On Android 16+, request the promoted ongoing / Live Update style if `flutter_local_notifications` supports it. Otherwise keep the normal ongoing notification and note the gap in `dev/progress.md`.
- [x] **Step 4: Foreground service type.**
  - Use the type Play accepts for user-started, user-visible polling at release time. Check Play's current foreground-service policy page, and record the type and reason in `dev/store/play.md` for the declaration.
  - Expected: `dataSync` (time-limited on Android 15+, which our 60-min cap respects) or `specialUse` with a property explaining it.
- [ ] **Step 5 (optional, only if you said yes to repeat alerts):** not done; no decision recorded for repeat alerts. "Repeat on weekdays at 07:50".
  - Exact alarm (`SCHEDULE_EXACT_ALARM`, explained before asking), and a boot receiver that reschedules.
  - Tests: `next fire time skips weekends`, `reschedules after reboot`.
- [x] **Step 6: Get-off alert on Android.**
  - Reuse `AlightTracker` from Task 13 in a foreground task of type `location`.
  - Start it only from the visible Route screen, after while-in-use permission.
  - Request positions every 15 s at balanced accuracy, and stop on `arrived` or `expired`.
  - If the app process dies, the service stops and its notification is removed.
  - Add the manifest test `location FGS declared; no ACCESS_BACKGROUND_LOCATION`.
- [x] **Step 7: Run** the tests, verify, and build the release bundle. Set `PlatformFeatures.alerts` and `alightAlert` to true on Android. **Commit** `feat(android): arrival and get-off alerts`.
- [ ] ⛔ HUMAN (issue #26): on a real phone, start an alert, lock the phone, and check that it fires, can be stopped, and stops itself. Record the screen video for Play's foreground-service declaration.

### Task 20: Play listing and Android launch readiness ✅

**Files:** `dev/store/play.md`, `test/store/listing_lengths_test.dart` (extended), `dev/store/screenshots/android-phone/`, `dev/store/screenshots/android-feature-1024x500.png`, `docs/index.html` and `docs/privacy/index.html` (add Android), `dev/release-notes-<version>.md`

- [x] **Step 1: Write `dev/store/play.md`** from spec §6:
  - title, short and full description;
  - category, tags, content-rating answers, target audience;
  - data-safety answers, each with its reason;
  - foreground-service declaration text for `dataSync`/`specialUse` and `location`.

  The length test checks: Play title ≤ 30, short ≤ 80, full ≤ 4000.
- [x] **Step 2: Android screenshots.** 8 frames plus the feature graphic, as golden tests. The widget, tile and notification frames are drawn mock-ups made from the real text functions.
- [x] **Step 3: Version, pages and build.**
  - Bump the version (shared with iOS, next build number).
  - Update the privacy and landing pages for Android.
  - Verify PASS; build the release bundle; upload to internal testing (D11). (Upload waits on issue #23.)
- [x] **Step 4: Commit** `chore: Play listing and Android launch readiness`.
- [ ] ⛔ HUMAN (issue #28): open the `needs-human` issue **Android launch**, which lists:
  1. the closed test has run 14 days with at least 12 testers;
  2. apply for production access;
  3. paste the listing and data safety;
  4. the foreground-service declarations, with videos;
  5. content rating and target audience;
  6. release;
  7. tell the harness session to ready R5.
