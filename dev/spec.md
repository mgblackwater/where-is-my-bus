# Where Is My Bus SG — Growth Design (iOS first, then Android)

**Status:** approved by the owner, 2026-12-01, with the recommended answers to §10 (see decision D12). **iOS first, with more features, in one iOS release**, then Android. **Source:** [research/2026-12-01-where-is-my-bus-growth.md](../../research/2026-12-01-where-is-my-bus-growth.md).

## 1. What this is

Where Is My Bus SG is live on the App Store (v1.0, April 2026) with almost no users. Today it does three things:
- nearby stops;
- arrivals at a stop;
- favourites with quick actions.

That is not enough to make anyone switch.

This design grows the **iOS app first, in one big update: iOS 2.0.** It adds:
- search;
- honest live/scheduled times;
- named favourites;
- a route view with first/last bus;
- a map;
- Home and Lock Screen widgets;
- a Live Activity countdown and arrival reminders;
- get-off alerts;
- Siri and a Control Center control.

It is numbered 2.0 because it is a different app from 1.0. That also gives a clear "new version" story for the listing, Reddit and press.

Android follows with the same shared features plus its own extras. These are a widget, a quick-settings tile, and alerts that run as a foreground service.

The app stays free, private and without a backend.

## 2. Positioning and principles

**One line:** *The honest bus app. Free, no ads, no login. Your bus on your Lock Screen, a nudge when to leave and when to get off, and it tells you when a time is only a guess.*

- **Free, no ads, no login, no tracking.**
  - No paywall, subscription or analytics SDK.
  - Reddit punished a paid bus app in October 2026.
  - Ad complaints dominate the big apps' reviews.
- **Match the iOS indies, beat the ad-supported leaders.**
  - Singabus (38k ratings) and SG BusLeh list no widgets and no Live Activities.
  - Small ad-free indies (Arriving, BusSing, 100Bus) have them, but only 50–250 ratings each.
  - Our edge is all of that, free, plus honest times and get-off alerts.
- **No server, and honest about the limits.**
  - iOS lets an app update a Live Activity or refresh in the background only now and then, unless it has a push server.
  - So the Live Activity counts down **on the device** from the latest estimate, says when that estimate was made, and refreshes whenever iOS lets the app run.
  - Arrival reminders are based on the latest estimate, and they say so. We never claim to be more live than we are.
- **Fewer taps.** Your bus on the Lock Screen, Home Screen, Control Center, Siri and quick actions.
- **Keep the stack.** Provider, Hive and dio stay; native pieces are small Swift (later Kotlin) targets. Do not migrate to Riverpod or sqflite.

## 3. Releases

| Release | Contents |
|---|---|
| **iOS 2.0** | F1 search · F2 honest ETA · F3 names, reorder, groups · F4 Siri and Control Center · F5 Live Activity + arrival reminder · F6 polish · F7 iOS widgets (Home, Lock Screen, StandBy) · F8 route view · F9 map · F10 get-off alert · new App Store listing |
| **Android launch** | Everything shared, plus Android widget, pinned shortcut, quick-settings tile, and arrival and get-off alerts as foreground services |

**Minimum iOS:** raise from 13 to **iOS 16**. That allows Lock Screen widgets, Live Activities (16.1) and App Intents. Features that need a newer iOS are offered only on that version:
- interactive widget refresh: iOS 17;
- the Control Center control: iOS 18.

Decision for you in §10.

**Android early start (optional):** a Play closed test needs 14 days with 12 testers. If you open the Play account early, an Android test build can start that clock while iOS 2.0 is in review (plan Task 17).

## 4. Features (ranked by impact against effort, iOS first)

Effort: S = about a day of loop work, M = 2–4 tasks, L = more.

| Rank | Feature | Ships in | Impact | Effort |
|---|---|---|---|---|
| 1 | F1 Search | iOS 2.0 | High: unusable without location today | S |
| 2 | F2 Honest ETA | iOS 2.0 | High: answers the top complaint; nobody else does it | S |
| 3 | F7 Widgets: Home, Lock Screen, StandBy | iOS 2.0 | High: the top "fewer taps" ask | M |
| 4 | F5 Live Activity + arrival reminder | iOS 2.0 | High: Dynamic Island and the Lock Screen while you walk to the stop | M |
| 5 | F8 Route view with first/last bus | iOS 2.0 | Medium-high; needed by F10 | M |
| 6 | F10 Get-off alert | iOS 2.0 | Medium-high: rare in SG apps; an accessibility win | M |
| 7 | F3 Names, reorder, groups | iOS 2.0 | Medium: the listing already promises names | S |
| 8 | F4 Siri / App Shortcuts + Control Center control | iOS 2.0 | Medium | M |
| 9 | F9 Map: nearby stops and live buses | iOS 2.0 | Medium | M |
| 10 | F6 Polish: dark mode, large text, wheelchair marker, onboarding, rating prompt | iOS 2.0 | Medium | S |

### F1 Search (both)

- A search field at the top of Home. Results come from the cached stop list plus a cached service list.
- **What you can search:**
  - **Stop code:** 5 digits, exact match first, then prefix.
  - **Stop name or road:** case-insensitive, all words in any order, against `Description` and `RoadName`. Short forms match both ways: Blk/Block, Opp/Opposite, Stn/Station, Ctr/Ctrl/Centre, Int/Interchange, Bt/Bukit, Jln/Jalan, Ave/Avenue, St/Street, Rd/Road.
  - **Bus service number** (`961`, `NR1`, `961M`): opens the route view (F8).
- Results show at most 50 rows, stops first, with the distance when location is known. Search runs on the device with no network call. Your last 5 stops show as recent.
- **Data:**
  - `BusStop` gains `roadName`.
  - The stop list **refreshes weekly**. This fixes the v1 bug where it was never refreshed.
  - `BusRoutes` (about 26k rows) and `BusServices` are cached the same way.

### F2 Honest ETA (both)

LTA's `BusArrival` v3 sends, for each of the next 3 buses:
- `Monitored`: 1 means the estimate comes from the bus's live GPS; 0 means it comes from the schedule;
- the bus's `Latitude` and `Longitude`.

The app reads neither today.

- **Live vs scheduled.** A scheduled time is shown lighter, with a clock icon and "sched." A one-time hint explains it. VoiceOver says "scheduled".
- **Data age.** "Updated 12 s ago", counting up. After a failed refresh, the old times grey out after 90 s, with "Couldn't refresh. Showing times from 2 min ago."
- **Stuck "Arr".** If the first bus has been "Arr" or "1 min" for 3 refreshes (about 90 s) and has moved under 50 m, show "Arr?" with "This bus hasn't moved. It may be delayed."
- **Ghost check.** A "live" time with lat/lng `0,0` is shown as scheduled.
- **"Why might this be wrong?"** A short sheet explaining:
  - all SG apps use the same LTA feed;
  - what live and scheduled mean;
  - LTA's feed has had outages (January and June 2026).

### F3 Favourite names, reorder and groups (both)

- **Rename** (long-press, at most 30 characters). The name shows in the app, quick actions, widgets, the Live Activity, Siri and the Control Center.
- **Reorder:** an **Edit** button turns on drag handles.
- **Groups:** "Going out" or "Coming back". The group that fits the time of day shows first, and you can turn this off.
- **Hive migration:** v1 records still load.
- **Icon fix:** quick actions get their missing `bus_icon` on both platforms.

### F4 Siri, App Shortcuts and the Control Center control (iOS)

- **App Shortcuts (App Intents):**
  - "When's my bus?" and "Next 961 in Where Is My Bus" answer with a spoken and shown result, for example "961 at Bt Batok Int: 4 minutes, live." The parameter is a favourite (an `AppEntity`).
  - "Start a bus alert" starts F5.
  - These also appear in Spotlight and the Shortcuts app, and can be used in automations, for example "every weekday at 07:45, show my bus".
- **Control Center control (iOS 18+):** a button "Next bus" that opens your chosen favourite. It can also be placed on the Lock Screen in place of the torch or camera button, or on the Action button.
- **Quick actions:** the long-press menu on the app icon keeps working, and now uses custom names.

### F5 Live Activity and arrival reminder (iOS)

- On Stop Detail or a favourite, tap 🔔 and choose "Remind me **N** min before". N is 1, 2, 3, 5 or 8; the default is 3.
- **The Live Activity** (Lock Screen and Dynamic Island) shows:
  - the service and stop, with the next time as a **live countdown on the device** (`Text(timerInterval:)`), so it ticks without network updates;
  - a "live" or "sched" mark;
  - "estimate from 08:12".
- **When it updates:**
  - every 20 s while the app is open;
  - whenever iOS gives the app background time (`BGAppRefreshTask`, and the get-off location session if one is running).
- **It goes stale honestly.** It sets `staleDate` to 3 minutes after the last fetch. When that passes, the Lock Screen view shows "Tap for live time", and the system marks it stale.
- **It ends itself** 5 minutes after the bus is due, or after 60 min.
- **The reminder** is a local notification scheduled for (estimated arrival − N min), and re-scheduled after every successful fetch. Its text is honest: "961 should be about 3 min from Bt Batok Int (estimate from 08:12). Open for the live time."
- **Limits:** at most 2 at once. It needs notification permission. No location is used.
- **Not in this round:** server pushes to update the Live Activity every few seconds in the background. That needs an APNs server, which we don't have (§9).

### F6 Polish (both)

- **Theme:** dark mode following the system, a checked colour scheme, and Material You on Android 12+.
- **Large text:** Dynamic Type up to the largest accessibility sizes, and complete VoiceOver labels.
- **Markers:** wheelchair-accessible bus (`Feature: WAB`) and bus type.
- **Onboarding:** one screen with four cards:
  - find your stop (with **Use my location** or **Search instead**);
  - tap ♡ to save a bus;
  - add the widget to your Lock Screen;
  - what "sched" means.
- **Location prompt:** "To show bus stops near you. Your location stays on your phone."
- **Rating prompt:** on the 5th day with live times, at most once per version, never after an error.
- **About:**
  - "Free, no ads, no tracking";
  - LTA DataMall and OneMap attributions;
  - "Not an LTA app";
  - privacy, rate, and a feedback `mailto:`.
- **Android only:** adaptive and themed icon, label, and predictive back.

### F7 Widgets (iOS 2.0; Android at its launch)

- **Package:** `home_widget`. The Flutter app writes a snapshot plus the favourites list into an App Group; a SwiftUI WidgetKit extension draws it.
- **Sizes:**
  - Home Screen small (1 favourite), medium (2), large (4);
  - Lock Screen rectangular (1) and inline (1);
  - StandBy (it uses the small layout).
- **Each row shows:** service number, name, the next 2 times with live/scheduled marks, and "as of 08:12".
- **Refresh:**
  - **Tap ↻ (iOS 17+):** an App Intent fetches from LTA inside the extension and reloads the widget without opening the app. On iOS 16, tapping opens the app.
  - **Timeline:** asks for a reload every 15 min. iOS decides the real rate, usually a few times an hour.
  - **Older than 5 min:** the times grey out with "Tap ↻ for live times". It never shows old times as current.
- **Tapping a row** opens that stop.
- **Android (later):** the same snapshot, drawn by an `AppWidgetProvider`, with WorkManager refresh.

### F8 Route view with first/last bus (both)

- Open from search (a service), from a bus row's ⋯ menu, or from a favourite. It shows:
  - both directions as tabs;
  - an ordered stop list with code and name, and the stop you came from highlighted;
  - first and last bus at each stop, for weekday, Saturday and Sunday;
  - the operator and category.
- Tapping a stop opens Stop Detail. **Get-off alert here** starts F10 (iOS 2.0).
- A **"Last bus soon"** chip shows on a favourite when its last bus today is within 30 minutes.

### F9 Map (both)

- **Package:** `flutter_map` with **OneMap** tiles (Singapore Land Authority, free, attribution required). Plan Task 9 checks OneMap's current terms first. If they don't fit, the map waits and the rest ships.
- **Nearby map:** a List | Map toggle on Home. It shows stops within 500 m and your location dot. Tapping a stop opens it.
- **Route map:** on the route view, the stops joined by a line, plus live bus positions (live ones only), each labelled with minutes. A caption says the line joins stops; it is not the road shape.
- **No location leaves the phone.** Tiles are requested by area and cached for 30 days.

### F10 Get-off (alight) alert (iOS 2.0; Android at its launch)

- In the route view, pick your stop and tap **Alert me before this stop**.
- **iOS:**
  - **Location:** the app starts a background location session from the screen you are on. It uses while-in-use permission, with the blue location indicator shown, `UIBackgroundModes: location`, and `CLBackgroundActivitySession` on iOS 17+.
  - **Alerts:**
    - vibrates and notifies one stop before your stop, and again within 300 m;
    - shows progress in the Live Activity ("3 stops to Bt Batok Ctrl");
    - stops on arrival or after 90 min.
  - **No "Always" permission is ever asked.**
- **Matching:** your position is matched to the nearest route stop at or after the last one matched. It never goes backwards, so loop services work.
- **Lost signal:** with no location fix for 2 minutes, it says "Lost location: watch for your stop."
- **Privacy:** nothing is recorded after the trip.
- **App Review:** the background location mode needs a clear reason in the review notes. The loop drafts it; you paste it in.

## 5. App Store search (ASO), for iOS 2.0

The loop writes all text to `dev/store/app-store.md`, and a test checks the character limits. You paste it in.

- **Name (30):** `Where Is My Bus SG: Bus Timing`. It adds a top search phrase and sets us apart from "Where's My Bus? (SG)".
- **Subtitle (30):** `Live bus countdown · No ads`.
- **Keywords (100, no spaces, none repeated from the name):** `arrival,lta,stop,next,eta,live,widget,lockscreen,alert,nearby,singapore,route,map,commute` (checked against the search-rank table before release).
- **Category:** Navigation (primary), Travel (secondary). Switch back if impressions drop after a month.
- **Screenshots** (iPhone 6.9" and iPad 13"; iPad stays because Apple doesn't allow removing it). Eight captioned frames:
  1. "Your bus on your Lock Screen" (the Live Activity and Dynamic Island);
  2. "Widgets for your daily buses";
  3. "Live or scheduled: know which";
  4. "Get an alert before your stop";
  5. "Search any stop, road or bus";
  6. "Every stop, first and last bus" (route view);
  7. "See the bus on the map";
  8. "Free. No ads. No login."

  Apple shows the first three in search results, so these carry the message.
- **Description:**
  - rewritten around the one line;
  - the "custom names" claim from v1.0 is now true;
  - says "Not an LTA app".
- **Promotional text** (170, editable any time): news for each release.
- **App Privacy:** stays "Data Not Collected". Location is used on the phone only, including during a get-off alert.
- **Ratings:** the in-app prompt, and a reply to every review.
- **Rhythm:** iOS 2.0, then the Android launch, then small updates every 4–6 weeks (fixes and review replies). Each update is a reason for a promotional-text refresh.

## 6. Android (after iOS 2.0)

Android ships the shared Flutter features plus:
- **Widget:** an `AppWidgetProvider` with WorkManager refresh and tap-to-refresh.
- **Quick access:** a pinned shortcut and a quick-settings tile "Next bus".
- **Alerts:** arrival and get-off alerts as user-started foreground services (types `dataSync` or `specialUse`, and `location`). These can poll every 20 s with no server. Android users get fully live alerts without a push server.

**App fixes:**
- Add `INTERNET` to the main manifest. **Today a release build cannot reach LTA.**
- Notification and foreground-service permissions. **Never** background location.
- Label, adaptive icon and predictive back.
- Release signing from `android/key.properties`.
- Target the API level Play requires.

**Application ID:** decide before the first upload; it can never change after that. Options:
- `com.mgblackwater.whereismybus` (recommended);
- keep `com.whereismybus.where_is_my_bus`.

**Play listing:**
- **Title:** `Where Is My Bus SG: Bus Timing`.
- **Short description:** `SG bus arrivals with widgets & alerts. Free, no ads, no login.`
- **Category:** Maps & Navigation.
- **Graphics:** 8 captioned screenshots and a feature graphic.
- **Data safety:** no data collected and none shared. Location is processed on the device only.
- **Foreground-service declarations:** with videos, recorded by you.

**Your steps:**
1. Create a new Play developer account. Your old account was closed in 2024.
2. Upload keystore and Play App Signing.
3. Service account access for test tracks (dashboard #17).
4. **Closed test with 12 testers for 14 days.**
5. Foreground-service videos and declarations.
6. Production access, listing, release.

Starting steps 1–4 while iOS 2.0 is being built saves two weeks.

## 7. Free channels

All posts are **drafts** in `ops/reddit/posts/`, written by a harness session. You approve and post them in the dashboard (D10, D11). Subreddit files start with `self_promo: no` until you check each sidebar.

| Draft | Subreddit | When | Angle |
|---|---|---|---|
| R1 | r/singapore (daily thread) or r/askSingapore, as the rules allow | iOS 2.0 | "I made a free, no-ads SG bus app: Lock Screen countdown, get-off alerts, and it tells you when a time is only scheduled." Disclosed. |
| R2 | r/singapore | iOS 2.0 + 1 week | "Why your bus app says 'Arr' for 5 minutes": the live vs scheduled explainer. Value first; the app is mentioned once. |
| R3 | r/iphone or r/apple (whichever allows dev posts) | iOS 2.0 + 2 weeks | Live Activity bus countdown, get-off alerts, free and no ads. |
| R4 | r/singapore / r/askSingapore | Android closed test | "Need 12 Android testers", with `tester_link`. |
| R5 | r/singapore, r/androidapps | Android launch | "Now on Android, with fully live alerts." |
| R6 | r/FlutterDev | After iOS 2.0 | Showcase: Flutter + WidgetKit + ActivityKit with no server. |

Other channels (you send; the loop writes the text in `dev/store/outreach.md`):
- a press tip to MS News and Mothership after iOS 2.0 ("free SG bus app tells you when to get off");
- Product Hunt;
- a one-page landing site on GitHub Pages;
- the README.

## 8. Measuring

There is no analytics in the app. Use the stores' numbers in the dashboard: App Store impressions, product page views, downloads, and ratings; later, Play installs and ratings.

**Targets:**
- 100 iOS ratings within 3 months of iOS 2.0;
- top 20 in the search API for "sg bus" and "bus arrival" within 2 months of iOS 2.0;
- Android launch within 8 weeks of iOS 2.0.

## 9. Out of scope for this round

- A push server for fully live Live Activities and background alerts on iOS.
- Apple Watch and Wear OS.
- Journey planning.
- MRT arrivals: not in DataMall.
- Road-shaped route lines.
- Languages other than English.
- A tip jar.
- Analytics and crash reporting.

## 10. Decisions for you (before the loop starts)

1. **Approve this design.**
2. **Work branch:** `growth` with `repos.tsv` status `improving` (recommended; the loop merges task PRs into `growth`, and only you merge `growth` into `main`). The alternative is to keep `published`, so every task PR waits for you.
3. **Raise minimum iOS to 16** (recommended). The alternative is to keep iOS 13, hiding widgets and Live Activities on older phones; that means more code and more test cases.
4. **App name** "Where Is My Bus SG: Bus Timing", and the Navigation category.
5. **Android application ID** (§6), needed only before the Android build.
6. **Version number:** iOS 2.0.0 (recommended), or 1.1.0 if you prefer.
7. **Mac for iOS tasks:** the iOS native tasks (widgets, Live Activity, Siri, Control) need Xcode, so their loop runs on the Mac, not the NUC.
