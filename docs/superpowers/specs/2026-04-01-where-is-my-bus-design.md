# Where Is My Bus — v1 Design Spec

## Overview

A Flutter mobile app for Singapore that shows real-time bus arrival times. Users find nearby stops via GPS, view arrival times, and favourite specific bus+stop pairs for quick access. The key feature is long-press quick actions on the app icon — commuters check their favourite bus arrivals without opening the app.

**Target:** Singapore (LTA DataMall API)
**Platform:** Flutter (iOS + Android)
**Architecture:** Client-only, no backend

## Architecture

```
┌─────────────────────────────┐
│       Flutter App           │
│                             │
│  ┌───────┐  ┌────────────┐  │
│  │  UI   │  │ State Mgmt │  │
│  │Screens│◄─┤ (Provider) │  │
│  └───────┘  └─────┬──────┘  │
│                   │         │
│  ┌────────────────┴──────┐  │
│  │   LTA DataMall Client │  │
│  │   (HTTP + API Key)    │  │
│  └────────────┬──────────┘  │
│               │             │
│  ┌────────────┴──────────┐  │
│  │  Local Storage (Hive) │  │
│  │  - Favourites         │  │
│  │  - Bus stop cache     │  │
│  └───────────────────────┘  │
└─────────────┬───────────────┘
              │ HTTPS
              ▼
     ┌─────────────────┐
     │ LTA DataMall API│
     └─────────────────┘
```

### Key Technology Choices

| Component | Choice | Reason |
|---|---|---|
| Framework | Flutter | Cross-platform iOS + Android from single codebase |
| State management | Provider | Simple, well-supported, right scale for this app |
| Local storage | Hive | Fast lightweight NoSQL for Flutter, no native dependencies |
| HTTP client | `dio` | Interceptors for API key injection, error handling |
| Location | `geolocator` | GPS access for nearby stops |
| Quick actions | `quick_actions` | Long-press app icon shortcuts on both platforms |

## Data Sources

### LTA DataMall API

| Endpoint | Purpose | When Called |
|---|---|---|
| `BusArrivalv2` | Real-time arrival times for a stop | On Stop Detail, Home favourites section, every 30s auto-refresh |
| `BusStops` | Full list of all bus stops (name, code, lat/lng) | Once on first launch, cached locally |

**API key:** Stored in the app. Free tier with registration at [LTA DataMall](https://datamall.lta.gov.sg/).

### Caching Strategy

- **Bus stop list** (~5,000 stops): Downloaded on first launch, stored in Hive. Refreshed weekly or manually.
- **Arrival times:** Never cached — always fetched live from API.
- **Favourites:** Stored locally in Hive, instant read/write.

## Data Models

```dart
// Stored in Hive
class BusStop {
  String busStopCode;    // e.g., "44229"
  String description;    // e.g., "Bt Batok Ctrl"
  double latitude;
  double longitude;
}

// Stored in Hive
class Favourite {
  String busStopCode;    // e.g., "44229"
  String serviceNo;      // e.g., "961"
  String stopDescription; // cached for display
  int sortOrder;          // user-defined ordering
}

// API response, not persisted
class BusArrival {
  String serviceNo;
  DateTime? nextBus;     // 1st arriving bus
  DateTime? nextBus2;    // 2nd arriving bus
  DateTime? nextBus3;    // 3rd arriving bus
  String load;           // SEA (seats), SDA (standing), LSD (limited)
  String type;           // SD (single deck), DD (double deck), BD (bendy)
}
```

## Screens

### 1. Home Screen

Split view with two sections:

**Top — Favourites:**
- List of favourite bus+stop pairs
- Each row: bus number, stop name, live arrival countdown (e.g., "3, 8, 15 min")
- Arrival times colour-coded: green (<5 min), orange (5-10 min), default (>10 min)
- Empty state: "No favourites yet. Tap a nearby stop to add one."

**Bottom — Nearby Stops:**
- GPS-based list of stops within 500m, sorted by distance
- Each row: stop code, stop name, distance (e.g., "120m")
- Tap a stop → navigate to Stop Detail screen
- Loading state while GPS acquires position
- Error state if location permission denied (with prompt to enable)

**Refresh behaviour:**
- Auto-refresh arrival times every 30 seconds (favourites section only)
- Pull-to-refresh on entire screen for immediate update (both sections)

### 2. Stop Detail Screen

Shows all bus services arriving at a selected stop.

**Header:** Stop name and stop code
**Refresh indicator:** "Last updated: 12:01 PM" with auto-refresh every 30s
**Bus list:** Each row contains:
- Bus service number (in a coloured badge)
- Arrival countdown for next 3 buses (e.g., "3 min · 8 min · 15 min")
- Bus type (SD/DD/BD) and load indicator (seats/standing/limited)
- Heart icon — tap to toggle favourite for this bus+stop pair

Pull-to-refresh for immediate update.

### 3. Quick Actions (Long Press App Icon)

Up to 4 favourite bus+stop pairs shown as quick action items on long-press of the app icon.

- Each item: bus number + stop name (e.g., "961 @ Bt Batok Ctrl")
- Tapping an item opens the app directly to that stop's Stop Detail screen
- Shows as many quick actions as the user has favourites, up to the 4 limit
- Quick actions update whenever favourites change (synced on app foreground/background)
- Uses `quick_actions` Flutter package (maps to iOS UIApplicationShortcutItem and Android App Shortcuts)
- If the user has no favourites, no quick actions are shown

## Navigation Flow

```
Long Press App Icon → Quick Action → Stop Detail
                                         │
Open App → Home (Favs + Nearby) → Tap Stop → Stop Detail → Tap ♡ → Back to Home
```

## Visual Style

- Clean and minimal, light background
- White cards with subtle borders/shadows
- System font
- Colour accents for bus arrival timing (green/orange/red)
- Bus service numbers in coloured rounded badges

## Error Handling

| Scenario | Behaviour |
|---|---|
| No internet | Show last-known data if available, display "No connection" banner |
| API error | Show error message with retry button |
| Location denied | Show prompt to enable location, hide nearby section |
| No nearby stops | Show "No bus stops within 500m" message |
| Empty favourites | Show helpful empty state with guidance |

## Future Considerations (Not in v1)

- Free backend alternative for API key security and cross-device sync
- Home screen widgets (iOS WidgetKit / Android widgets)
- Search by stop number, stop name, or bus service number
- Bus route map view
- Dark mode support
- Expansion to other cities (Myanmar/Yangon)
