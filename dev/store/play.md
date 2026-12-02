# Google Play notes — Where Is My Bus SG

Task 20 fills in the full listing. This file starts with the foreground-service declarations (Task 19).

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
