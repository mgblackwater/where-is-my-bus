# Progress

2026-12-01 Task 0 growth branch set up (Flutter 3.41.x on PATH) — direct push — dart format only, CI added, VERIFY PASS
2026-12-01 Task 1 Platform basics — PR #1 — iOS 16 + Podfile.lock, Android manifest/label/predictive back/minSdk 24, adaptive+themed icon, bus_icon both platforms, key.properties signing, app ID com.mgblackwater.whereismybus
2026-12-02 Task 2 Stop data refresh, road names, routes and services cache — PR #2 — roadName was already in v1 (5-field adapter), so no adapter change; RouteRepository stores one list per service|direction
2026-12-02 Task 3 Search (F1) — PR #3 — search field in the app bar; service results open ServiceStopsScreen until F8; widget-test Hive writes seeded in setUpAll (fake-async writes never flush)
2026-12-02 Task 4 Honest ETA rules — PR #4 — a bus counts as live only when Monitored 1 and both coordinates are real; logic only, UI in Task 5
2026-12-02 Task 5 Honest ETA UI and wheelchair marker — PR #5 — AppClock and HintService are providers; grey-out is re-checked on each 30 s refresh
2026-12-02 Task 6 Favourite names, reorder and groups — PR #6 — also wires Task 5's sched/Arr?/stale styling into Home favourites (missed in PR #5); going out before 12:00
2026-12-02 Task 7 Polish — PR #8 — dynamic_color 1.8.1 (1.9.0 fails the Android build), package_info_plus ^9; HUMAN issue #7 for feedback email and App Store ID
2026-12-02 Task 8 Route view and first/last bus — PR #9 — service day starts 04:00; public holidays not yet treated as Sunday (no holiday list)
2026-12-02 Task 9 OneMap terms check (docs/maps and legal/termsofuse, read 2026-12-02): tiles at https://www.onemap.gov.sg/maps/tiles/Default/{z}/{x}/{y}.png need no token; logo + attribution required ("OneMap © contributors | Singapore Land Authority" used; exact wording not given by OneMap); no rate limits stated; free now, SLA may charge or change terms without notice; terms ask app builders to register as a developer — owner to do (needs-human issue #10); 30-day device cache not expressly addressed.
2026-12-02 Task 9 Map — PR #11 — no extra cache package: flutter_map 8.4's built-in cache with overrideFreshAge 30 days
2026-12-02 Task 10 Widget snapshot — PR #12 — snapshot keys: snapshot, favourites, lta_api_key in App Group group.com.whereismybus.whereIsMyBus; widget kind BusWidget
2026-12-02 Task 11 iOS widgets — PR #14 — Mac only: extension target added with the xcodeproj gem (CocoaPods' copy); Swift tests run with `xcodebuild test -workspace ios/Runner.xcworkspace -scheme Runner -destination 'id=<iPhone simulator>' -only-testing:RunnerTests` after `flutter build ios --simulator --debug`; HUMAN issue #13 (App Group in portal, real-device check)
2026-12-02 Task 12 Live Activity and arrival reminder — PR #16 — background refresh: BGAppRefreshTask sg.whereismybus.refresh is requested only while an alert runs; iOS decides if and when it runs, and nothing depends on it (the countdown ticks on-device, the activity goes stale at 3 min, the reminder is already scheduled). Live Activity needs iOS 16.2 (stale state). Plugin pins for Flutter 3.41: live_activities ^2.4.9, flutter_local_notifications ^22.3.3. HUMAN issue #15 (real-iPhone check).
2026-12-02 Task 13 Get-off alert — PR #18 — CLBackgroundActivitySession is held by our own native channel (geolocator does not create one); test tracks are synthetic (no live LTA data offline), a straight route and a loop service; HUMAN issue #17 (real trip).
2026-12-02 Task 14 Siri, Shortcuts, Control Center — PR #20 — App Shortcuts must live in the app target, so NextBusIntent/StartAlertIntent/AppShortcuts are in Runner (they run in the app's process without opening it); the Control widget is in BusWidget; HUMAN issue #19.
2026-12-02 Task 15 search-rank baseline ("before" 2.0; iTunes search API, SG store, same method as research §1.3):
| Search | Our position |
|---|---|
| where is my bus sg | 1 of 14 |
| sg bus | 80 of 160 |
| bus arrival | 91 of 184 |
| singapore bus | not in top 163 |
| bus timing | 178 of 193 |
| bus stop | not in top 185 |
2026-12-02 Task 15 iOS 2.0 store text, screenshots and readiness — PR #22 — screenshots: SCREENSHOTS=1 flutter test test/store/screenshots_test.dart --update-goldens (Mac fonts; skipped otherwise); TestFlight upload blocked: harness upload tool pins Flutter 3.38.5, app needs 3.41 (issue #21).
2026-12-02 Task 16 skipped by the loop: it is a harness session's job (Reddit drafts), started by the owner after iOS 2.0.
2026-12-02 Task 17 Android widget and test build — PR #24 — JVM tests: `JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" ./gradlew :app:testDebugUnitTest` in android/ (plain `testDebugUnitTest` also runs plugin tests, and geolocator_android's fail); upload blocked on the Play account, keys and the upload tool's Flutter pin (issue #23).
2026-12-02 Task 18 Android pinned shortcut and quick-settings tile — PR #25 — the tile reuses the 'control_favourite' choice and the widget snapshot; no new dependencies.
2026-12-02 Task 19 Android alerts — PR #27 — FGS type dataSync for arrival polling (Play: user-initiated fetch; 60-min cap fits Android 15's 6 h/day), geolocator's location service for get-off; one combined ongoing notification instead of one per alert; Android 16 Live Update style not available in flutter_local_notifications 22.x (gap); optional repeat alerts (Step 5) skipped, no decision recorded; HUMAN issue #26.
2026-12-02 Task 20 Play listing and Android launch readiness — PR #29 — version 2.0.0+5 shared by iOS and Android; Android screenshots via SCREENSHOTS=1 (plain-name "android"); HUMAN issue #28 (Android launch). All plan tasks the loop owns are done; open owner items: #7, #10, #13, #15, #17, #19, #21, #23, #26, #28; Task 16 is a harness session's.
