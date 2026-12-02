# App Review notes (iOS 2.0)

Paste the relevant parts into App Store Connect → App Review Information → Notes.

## Background location (UIBackgroundModes: location)

Where Is My Bus SG uses background location for one feature only: the **get-off alert**.

- You start it yourself, on the route screen of a bus: tap ⋯ next to your stop, then **Get-off alert here**.
- It needs only **While Using the App** permission. The app never asks for "Always".
- While it runs, iOS shows the blue location indicator. On iOS 17+ the app also holds a `CLBackgroundActivitySession`.
- It warns you one stop before your stop, and again within 300 m. Then it **stops by itself** when you arrive, after 90 minutes, or when you tap Stop (on Home or in the Live Activity).
- Your location is compared with the bus route on the phone. It is never sent anywhere, and nothing is kept after the trip.
- Force-quitting the app ends the session.

**To try it:**
1. Search for a bus (for example **961**) and open it.
2. Tap ⋯ next to any stop ahead of you, then **Get-off alert here**.
3. Allow location "While Using the App" and allow notifications.

## Live Activities and notifications

- The arrival reminder (🔔 on a bus) shows a countdown Live Activity and sends one local notification before the bus is due. No push server is used.
- `BGAppRefreshTask` (`sg.whereismybus.refresh`) is requested only while a reminder is running, to refresh the countdown.

## Data

Bus times come from LTA DataMall. Map tiles come from OneMap (Singapore Land Authority). There are no accounts, no ads and no analytics.
