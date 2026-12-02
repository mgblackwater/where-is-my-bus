# Google Play listing — Where Is My Bus SG 2.0.0

Paste each block into Play Console as it is. `test/store/listing_lengths_test.dart` checks the limits. Every feature named here is on branch `growth` for Android.

## Play title

```
Where Is My Bus SG: Bus Timing
```

## Short description

```
SG bus arrivals with widgets & alerts. Free, no ads, no login.
```

## Full description

```
Know when your bus is really coming.

Where Is My Bus SG shows Singapore bus arrivals from LTA DataMall, and tells you honestly how sure each time is. A time marked "live" comes from the bus's GPS. A time marked "sched" comes from the timetable. If a bus says "Arr" but hasn't moved, you see "Arr?" instead of a false promise.

YOUR BUS, WITHOUT OPENING THE APP
• Home-screen widget for your saved buses: 2×2, 4×2 or 4×4, with Material You colours.
• Quick-settings tile "Next bus".
• Pin a saved bus to your home screen.
• Arrival alerts: tap 🔔, choose how early, and a notification counts down and reminds you before the bus comes.

FIND ANY BUS
• Search by stop name, stop code, road or bus number.
• Nearby stops, as a list or on a map.
• Every stop on a route, with first and last bus for weekdays, Saturdays and Sundays.
• Live buses on the map.

GET OFF AT THE RIGHT STOP
• Start a get-off alert and the app warns you one stop before your stop, and again when you are close. It uses your location only during the trip you start, and nothing leaves your phone.

MADE FOR DAILY USE
• Give your saved buses your own names, put them in order, and group them into "Going out" and "Coming back".
• Wheelchair-accessible buses are marked.
• Dark mode and large text.

FREE AND PRIVATE
• Free. No ads. No login. No tracking.
• Your location stays on your phone.

Bus data: LTA DataMall. Map: OneMap, Singapore Land Authority.
Not an LTA app. Made by an independent developer in Singapore.
```

## Release notes (2.0.0, What's new, max 500)

```
First Android release: live or scheduled bus times, search by stop, road or bus, route view with first and last bus, a map, home-screen widget, quick-settings tile, arrival and get-off alerts. Free, no ads, no login.
```

## Store settings

- **App category:** Maps & Navigation.
- **Tags:** Navigation, Public transit, Travel & local.
- **Contact:** the feedback email (issue #7); website https://mgblackwater.github.io/where-is-my-bus/.
- **Privacy policy:** https://mgblackwater.github.io/where-is-my-bus/privacy/

## Content rating (IARC questionnaire)

- Category: **Reference, News, or Educational** → no; choose **All Other App Types**.
- Violence, sexuality, language, controlled substances, gambling: **No** to all.
- User interaction: users can't talk to each other, share content or their location with others, or buy things: **No** to all.
- Expected rating: **Everyone / PEGI 3**.

## Target audience and content

- **Target age groups:** 13–15, 16–17 and 18+. The app is not designed for children, so "Under 13" stays unticked.
- **Appeals to children:** No.
- **Ads:** the app contains no ads.
- **Government app:** No. Say "Not an LTA app" where asked.

## Data safety

- **Does your app collect or share any of the required user data types?** No.
  - Location is used **on the device only**, for nearby stops, the map and the get-off alert. It is never sent off the device, and Play doesn't count on-device-only use as collection.
  - Saved buses and settings stay on the device.
  - Requests to LTA DataMall and OneMap carry stop codes, bus numbers and map areas, not personal data.
- **Is all data encrypted in transit?** Yes (HTTPS).
- **Can users request deletion?** There is nothing stored off the device; uninstalling deletes everything.

## Foreground services (App content → Foreground service permissions)

Checked against Android's "Foreground service types" and "Foreground service timeouts" pages, and Play's "Understanding foreground service … requirements" page, on 2 December 2026.

### 1. Arrival alerts: `dataSync`

- **What it does:** after you tap 🔔 on a bus and then **Start**, the app fetches that bus's arrival time from LTA DataMall every 20 seconds. An ongoing notification shows the countdown ("Watching 961 at Bt Batok Int: 4 min, live"), and a high-priority notification fires a few minutes before the bus comes.
- **Why `dataSync`:** Android defines it as data transfer, including "fetch data" over a network, and Play describes it as for user-initiated features. Here you start the fetching yourself, and it stops itself.
- **Limits:** at most 2 alerts. Each ends 5 minutes after the bus is due, or after 60 minutes. The notification has a **Stop** button, and the service stops with the app (`stopWithTask`). Android 15's 6-hours-a-day `dataSync` budget is far above this.
- **If it were interrupted:** you would miss the "your bus is coming" reminder you asked for and might miss the bus.
- **Video:** open a stop, tap 🔔 on a bus, then **Start**. Lock the phone, show the ongoing notification counting down, then the reminder. Tap **Stop**.

### 2. Get-off alert: `location` (geolocator's service)

- **What it does:** after you tap ⋯ next to your stop on a bus route and then **Get-off alert here**, the app follows your position during that ride. It warns you one stop before your stop and again within 300 m.
- **Permissions:** while-in-use location only. The service is started from the visible Route screen. The app never asks for or declares `ACCESS_BACKGROUND_LOCATION`. `FOREGROUND_SERVICE_LOCATION` is declared.
- **Limits:** it stops on arrival, after 90 minutes, or on **Stop**, and with the app. Positions are not stored or sent anywhere.
- **Play use case:** navigation (ride tracking).
- **Video:** open a bus route, choose a stop, tap **Get-off alert here**, allow location while using the app, ride, and show the warnings and the automatic stop.

## Android 16 "Live Updates"

`flutter_local_notifications` (22.x, the version that runs on this Flutter) does not offer the promoted ongoing / Live Update style. The ongoing notification is a normal one for now (gap noted in `dev/progress.md`).
