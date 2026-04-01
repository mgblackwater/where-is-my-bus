# Where Is My Bus — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a Flutter mobile app that shows real-time Singapore bus arrivals with favourites (bus+stop pairs) and app icon quick actions.

**Architecture:** Client-only Flutter app calling LTA DataMall API directly. Local storage with Hive for favourites and bus stop cache. Provider for state management. No backend.

**Tech Stack:** Flutter 3.41.4, Dart 3.11.1, Provider, Hive, Dio, Geolocator, Quick Actions

---

## File Structure

```
lib/
  main.dart                          # App entry, Hive init, provider setup
  app.dart                           # MaterialApp, routing, quick actions setup
  models/
    bus_stop.dart                    # BusStop model + Hive adapter
    bus_stop.g.dart                  # Generated Hive adapter
    bus_arrival.dart                 # BusArrival model (API response)
    favourite.dart                   # Favourite model + Hive adapter
    favourite.g.dart                 # Generated Hive adapter
  services/
    lta_api_service.dart            # Dio HTTP client for LTA DataMall
    bus_stop_cache_service.dart     # Download & cache all bus stops
    favourites_service.dart         # CRUD for favourite bus+stop pairs
    location_service.dart           # GPS position & nearby stop lookup
  providers/
    home_provider.dart              # Home screen state (favourites arrivals, nearby stops)
    stop_detail_provider.dart       # Stop detail screen state (all arrivals at a stop)
  screens/
    home_screen.dart                # Split view: favourites + nearby stops
    stop_detail_screen.dart         # All buses at a stop, favourite toggle
  widgets/
    favourite_tile.dart             # Single favourite row with arrival times
    nearby_stop_tile.dart           # Single nearby stop row with distance
    bus_arrival_tile.dart           # Single bus service row on stop detail
    arrival_time_text.dart          # Formatted arrival countdown text
    load_indicator.dart             # Bus load indicator (seats/standing/limited)
    empty_state.dart                # Reusable empty state widget
test/
  models/
    bus_stop_test.dart
    bus_arrival_test.dart
    favourite_test.dart
  services/
    lta_api_service_test.dart
    bus_stop_cache_service_test.dart
    favourites_service_test.dart
    location_service_test.dart
```

---

## Task 1: Project Scaffolding

**Files:**
- Create: Flutter project via `flutter create`
- Modify: `pubspec.yaml` (add dependencies)
- Create: `.gitignore` updates

- [ ] **Step 1: Create Flutter project**

Run:
```bash
cd /Users/kyawwin/projects/where-is-my-bus
# Remove existing files first (spec docs will be re-added)
flutter create --project-name where_is_my_bus --org com.whereismybus .
```

Expected: Flutter project created with standard structure.

- [ ] **Step 2: Add dependencies to pubspec.yaml**

Replace the `dependencies` and `dev_dependencies` sections in `pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  provider: ^6.1.5
  hive: ^2.2.3
  hive_flutter: ^1.1.0
  dio: ^5.9.2
  geolocator: ^14.0.2
  quick_actions: ^1.1.0
  permission_handler: ^12.0.1
  intl: ^0.20.2

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^5.0.0
  hive_generator: ^2.0.1
  build_runner: ^2.4.15
  mockito: ^5.4.6
  build_verify: ^3.1.0
```

- [ ] **Step 3: Install dependencies**

Run:
```bash
flutter pub get
```

Expected: All packages resolved successfully.

- [ ] **Step 4: Update .gitignore**

Append to `.gitignore`:

```
# Superpowers brainstorm artifacts
.superpowers/

# Environment config
.env
```

- [ ] **Step 5: Add iOS location permission to Info.plist**

In `ios/Runner/Info.plist`, add inside the `<dict>` block:

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>We need your location to find nearby bus stops.</string>
```

- [ ] **Step 6: Add Android location permission to AndroidManifest.xml**

In `android/app/src/main/AndroidManifest.xml`, add before the `<application>` tag:

```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

- [ ] **Step 7: Verify project compiles**

Run:
```bash
flutter analyze
```

Expected: No issues found.

- [ ] **Step 8: Commit**

```bash
git add -A
git commit -m "feat: scaffold Flutter project with dependencies"
```

---

## Task 2: Data Models

**Files:**
- Create: `lib/models/bus_stop.dart`
- Create: `lib/models/bus_arrival.dart`
- Create: `lib/models/favourite.dart`
- Create: `test/models/bus_stop_test.dart`
- Create: `test/models/bus_arrival_test.dart`
- Create: `test/models/favourite_test.dart`

- [ ] **Step 1: Write BusStop model tests**

Create `test/models/bus_stop_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/models/bus_stop.dart';

void main() {
  group('BusStop', () {
    test('fromJson parses LTA API response correctly', () {
      final json = {
        'BusStopCode': '01012',
        'RoadName': 'Victoria St',
        'Description': 'Hotel Grand Pacific',
        'Latitude': 1.29685,
        'Longitude': 103.853,
      };

      final stop = BusStop.fromJson(json);

      expect(stop.busStopCode, '01012');
      expect(stop.roadName, 'Victoria St');
      expect(stop.description, 'Hotel Grand Pacific');
      expect(stop.latitude, 1.29685);
      expect(stop.longitude, 103.853);
    });

    test('toJson produces correct map', () {
      final stop = BusStop(
        busStopCode: '01012',
        roadName: 'Victoria St',
        description: 'Hotel Grand Pacific',
        latitude: 1.29685,
        longitude: 103.853,
      );

      final json = stop.toJson();

      expect(json['BusStopCode'], '01012');
      expect(json['RoadName'], 'Victoria St');
      expect(json['Description'], 'Hotel Grand Pacific');
    });
  });
}
```

- [ ] **Step 2: Write BusArrival model tests**

Create `test/models/bus_arrival_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/models/bus_arrival.dart';

void main() {
  group('BusArrival', () {
    test('fromJson parses LTA BusArrival response correctly', () {
      final json = {
        'ServiceNo': '15',
        'Operator': 'GAS',
        'NextBus': {
          'EstimatedArrival': '2026-04-01T16:41:48+08:00',
          'Load': 'SEA',
          'Feature': 'WAB',
          'Type': 'SD',
        },
        'NextBus2': {
          'EstimatedArrival': '2026-04-01T16:50:00+08:00',
          'Load': 'SDA',
          'Feature': '',
          'Type': 'DD',
        },
        'NextBus3': {
          'EstimatedArrival': '',
          'Load': '',
          'Feature': '',
          'Type': '',
        },
      };

      final arrival = BusArrival.fromJson(json);

      expect(arrival.serviceNo, '15');
      expect(arrival.operator, 'GAS');
      expect(arrival.nextBus, isNotNull);
      expect(arrival.nextBus!.load, 'SEA');
      expect(arrival.nextBus!.type, 'SD');
      expect(arrival.nextBus2, isNotNull);
      expect(arrival.nextBus3, isNull);
    });

    test('ArrivalInfo.minutesAway calculates correctly', () {
      final now = DateTime.now();
      final info = ArrivalInfo(
        estimatedArrival: now.add(const Duration(minutes: 5, seconds: 30)),
        load: 'SEA',
        feature: 'WAB',
        type: 'SD',
      );

      // Should round down to 5 minutes
      expect(info.minutesAway, 5);
    });

    test('ArrivalInfo.minutesAway returns 0 for arriving bus', () {
      final now = DateTime.now();
      final info = ArrivalInfo(
        estimatedArrival: now.add(const Duration(seconds: 30)),
        load: 'SEA',
        feature: '',
        type: 'SD',
      );

      expect(info.minutesAway, 0);
    });

    test('ArrivalInfo.displayText shows Arr for 0 minutes', () {
      final now = DateTime.now();
      final info = ArrivalInfo(
        estimatedArrival: now.add(const Duration(seconds: 20)),
        load: 'SEA',
        feature: '',
        type: 'SD',
      );

      expect(info.displayText, 'Arr');
    });

    test('ArrivalInfo.displayText shows minutes for future arrival', () {
      final now = DateTime.now();
      final info = ArrivalInfo(
        estimatedArrival: now.add(const Duration(minutes: 8)),
        load: 'SDA',
        feature: '',
        type: 'DD',
      );

      expect(info.displayText, '8 min');
    });
  });
}
```

- [ ] **Step 3: Write Favourite model tests**

Create `test/models/favourite_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/models/favourite.dart';

void main() {
  group('Favourite', () {
    test('creates with required fields', () {
      final fav = Favourite(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
        sortOrder: 0,
      );

      expect(fav.busStopCode, '44229');
      expect(fav.serviceNo, '961');
      expect(fav.stopDescription, 'Bt Batok Ctrl');
      expect(fav.sortOrder, 0);
    });

    test('key generates unique identifier', () {
      final fav = Favourite(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
        sortOrder: 0,
      );

      expect(fav.key, '44229_961');
    });

    test('two favourites with same stop and service have same key', () {
      final fav1 = Favourite(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
        sortOrder: 0,
      );
      final fav2 = Favourite(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
        sortOrder: 1,
      );

      expect(fav1.key, fav2.key);
    });
  });
}
```

- [ ] **Step 4: Run tests to verify they fail**

Run:
```bash
flutter test test/models/
```

Expected: FAIL — models don't exist yet.

- [ ] **Step 5: Implement BusStop model**

Create `lib/models/bus_stop.dart`:

```dart
import 'package:hive/hive.dart';

part 'bus_stop.g.dart';

@HiveType(typeId: 0)
class BusStop extends HiveObject {
  @HiveField(0)
  final String busStopCode;

  @HiveField(1)
  final String roadName;

  @HiveField(2)
  final String description;

  @HiveField(3)
  final double latitude;

  @HiveField(4)
  final double longitude;

  BusStop({
    required this.busStopCode,
    required this.roadName,
    required this.description,
    required this.latitude,
    required this.longitude,
  });

  factory BusStop.fromJson(Map<String, dynamic> json) {
    return BusStop(
      busStopCode: json['BusStopCode'] as String,
      roadName: json['RoadName'] as String,
      description: json['Description'] as String,
      latitude: (json['Latitude'] as num).toDouble(),
      longitude: (json['Longitude'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'BusStopCode': busStopCode,
      'RoadName': roadName,
      'Description': description,
      'Latitude': latitude,
      'Longitude': longitude,
    };
  }
}
```

- [ ] **Step 6: Implement BusArrival model**

Create `lib/models/bus_arrival.dart`:

```dart
class ArrivalInfo {
  final DateTime estimatedArrival;
  final String load;
  final String feature;
  final String type;

  ArrivalInfo({
    required this.estimatedArrival,
    required this.load,
    required this.feature,
    required this.type,
  });

  int get minutesAway {
    final diff = estimatedArrival.difference(DateTime.now()).inMinutes;
    return diff < 0 ? 0 : diff;
  }

  String get displayText {
    final mins = minutesAway;
    return mins <= 0 ? 'Arr' : '$mins min';
  }

  String get loadDescription {
    switch (load) {
      case 'SEA':
        return 'Seats available';
      case 'SDA':
        return 'Standing available';
      case 'LSD':
        return 'Limited standing';
      default:
        return '';
    }
  }

  String get typeDescription {
    switch (type) {
      case 'SD':
        return 'Single deck';
      case 'DD':
        return 'Double deck';
      case 'BD':
        return 'Bendy';
      default:
        return '';
    }
  }

  String get typeShort => type;

  factory ArrivalInfo.fromJson(Map<String, dynamic> json) {
    return ArrivalInfo(
      estimatedArrival: DateTime.parse(json['EstimatedArrival'] as String),
      load: json['Load'] as String? ?? '',
      feature: json['Feature'] as String? ?? '',
      type: json['Type'] as String? ?? '',
    );
  }
}

class BusArrival {
  final String serviceNo;
  final String operator;
  final ArrivalInfo? nextBus;
  final ArrivalInfo? nextBus2;
  final ArrivalInfo? nextBus3;

  BusArrival({
    required this.serviceNo,
    required this.operator,
    this.nextBus,
    this.nextBus2,
    this.nextBus3,
  });

  factory BusArrival.fromJson(Map<String, dynamic> json) {
    return BusArrival(
      serviceNo: json['ServiceNo'] as String,
      operator: json['Operator'] as String,
      nextBus: _parseArrivalInfo(json['NextBus'] as Map<String, dynamic>?),
      nextBus2: _parseArrivalInfo(json['NextBus2'] as Map<String, dynamic>?),
      nextBus3: _parseArrivalInfo(json['NextBus3'] as Map<String, dynamic>?),
    );
  }

  static ArrivalInfo? _parseArrivalInfo(Map<String, dynamic>? json) {
    if (json == null) return null;
    final arrival = json['EstimatedArrival'] as String? ?? '';
    if (arrival.isEmpty) return null;
    return ArrivalInfo.fromJson(json);
  }
}
```

- [ ] **Step 7: Implement Favourite model**

Create `lib/models/favourite.dart`:

```dart
import 'package:hive/hive.dart';

part 'favourite.g.dart';

@HiveType(typeId: 1)
class Favourite extends HiveObject {
  @HiveField(0)
  final String busStopCode;

  @HiveField(1)
  final String serviceNo;

  @HiveField(2)
  final String stopDescription;

  @HiveField(3)
  int sortOrder;

  Favourite({
    required this.busStopCode,
    required this.serviceNo,
    required this.stopDescription,
    required this.sortOrder,
  });

  String get key => '${busStopCode}_$serviceNo';
}
```

- [ ] **Step 8: Generate Hive adapters**

Run:
```bash
dart run build_runner build --delete-conflicting-outputs
```

Expected: `bus_stop.g.dart` and `favourite.g.dart` generated.

- [ ] **Step 9: Run tests to verify they pass**

Run:
```bash
flutter test test/models/
```

Expected: All tests PASS.

- [ ] **Step 10: Commit**

```bash
git add lib/models/ test/models/
git commit -m "feat: add BusStop, BusArrival, and Favourite data models"
```

---

## Task 3: LTA API Service

**Files:**
- Create: `lib/services/lta_api_service.dart`
- Create: `test/services/lta_api_service_test.dart`

- [ ] **Step 1: Write LTA API service tests**

Create `test/services/lta_api_service_test.dart`:

```dart
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/models/bus_arrival.dart';
import 'package:where_is_my_bus/models/bus_stop.dart';
import 'package:where_is_my_bus/services/lta_api_service.dart';

// Simple fake interceptor to mock API responses
class FakeInterceptor extends Interceptor {
  final Map<String, dynamic> Function(String path, Map<String, dynamic>? params)
      handler;

  FakeInterceptor(this.handler);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler_) {
    final data = handler(options.path, options.queryParameters);
    handler_.resolve(Response(
      requestOptions: options,
      statusCode: 200,
      data: data,
    ));
  }
}

void main() {
  group('LtaApiService', () {
    late Dio dio;
    late LtaApiService service;

    test('fetchBusArrivals parses response correctly', () async {
      dio = Dio(BaseOptions(baseUrl: 'https://datamall2.mytransport.sg'));
      dio.interceptors.add(FakeInterceptor((path, params) {
        expect(path, contains('BusArrival'));
        expect(params?['BusStopCode'], '83139');
        return {
          'Services': [
            {
              'ServiceNo': '15',
              'Operator': 'GAS',
              'NextBus': {
                'EstimatedArrival': '2026-04-01T16:41:48+08:00',
                'Load': 'SEA',
                'Feature': 'WAB',
                'Type': 'SD',
              },
              'NextBus2': {
                'EstimatedArrival': '2026-04-01T16:50:00+08:00',
                'Load': 'SDA',
                'Feature': '',
                'Type': 'DD',
              },
              'NextBus3': {
                'EstimatedArrival': '',
                'Load': '',
                'Feature': '',
                'Type': '',
              },
            },
          ],
        };
      }));
      service = LtaApiService(dio: dio);

      final arrivals = await service.fetchBusArrivals('83139');

      expect(arrivals, hasLength(1));
      expect(arrivals[0].serviceNo, '15');
      expect(arrivals[0].nextBus, isNotNull);
      expect(arrivals[0].nextBus!.load, 'SEA');
      expect(arrivals[0].nextBus2, isNotNull);
      expect(arrivals[0].nextBus3, isNull);
    });

    test('fetchAllBusStops paginates until empty', () async {
      var callCount = 0;
      dio = Dio(BaseOptions(baseUrl: 'https://datamall2.mytransport.sg'));
      dio.interceptors.add(FakeInterceptor((path, params) {
        callCount++;
        final skip = params?['\$skip'] as int? ?? 0;
        if (skip == 0) {
          return {
            'value': [
              {
                'BusStopCode': '01012',
                'RoadName': 'Victoria St',
                'Description': 'Hotel Grand Pacific',
                'Latitude': 1.29685,
                'Longitude': 103.853,
              },
            ],
          };
        }
        return {'value': []};
      }));
      service = LtaApiService(dio: dio);

      final stops = await service.fetchAllBusStops();

      expect(stops, hasLength(1));
      expect(stops[0].busStopCode, '01012');
      expect(callCount, 2); // First page + empty page
    });
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run:
```bash
flutter test test/services/lta_api_service_test.dart
```

Expected: FAIL — service doesn't exist yet.

- [ ] **Step 3: Implement LTA API service**

Create `lib/services/lta_api_service.dart`:

```dart
import 'package:dio/dio.dart';
import '../models/bus_arrival.dart';
import '../models/bus_stop.dart';

class LtaApiService {
  static const String _baseUrl = 'https://datamall2.mytransport.sg';
  static const String _busArrivalPath = '/ltaodataservice/v3/BusArrival';
  static const String _busStopsPath = '/ltaodataservice/BusStops';
  static const int _pageSize = 500;

  final Dio _dio;

  LtaApiService({Dio? dio, String? apiKey})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: _baseUrl,
                headers: {
                  'AccountKey': apiKey ?? '',
                  'accept': 'application/json',
                },
              ),
            );

  Future<List<BusArrival>> fetchBusArrivals(String busStopCode,
      {String? serviceNo}) async {
    final params = <String, dynamic>{'BusStopCode': busStopCode};
    if (serviceNo != null) {
      params['ServiceNo'] = serviceNo;
    }

    final response = await _dio.get(_busArrivalPath, queryParameters: params);
    final services = response.data['Services'] as List<dynamic>? ?? [];

    return services
        .map((s) => BusArrival.fromJson(s as Map<String, dynamic>))
        .toList();
  }

  Future<List<BusStop>> fetchAllBusStops() async {
    final allStops = <BusStop>[];
    var skip = 0;

    while (true) {
      final params = <String, dynamic>{};
      if (skip > 0) {
        params['\$skip'] = skip;
      }

      final response = await _dio.get(_busStopsPath, queryParameters: params);
      final values = response.data['value'] as List<dynamic>? ?? [];

      if (values.isEmpty) break;

      allStops.addAll(
        values.map((v) => BusStop.fromJson(v as Map<String, dynamic>)),
      );
      skip += _pageSize;
    }

    return allStops;
  }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run:
```bash
flutter test test/services/lta_api_service_test.dart
```

Expected: All tests PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/services/lta_api_service.dart test/services/lta_api_service_test.dart
git commit -m "feat: add LTA DataMall API service with bus arrivals and stops"
```

---

## Task 4: Bus Stop Cache Service

**Files:**
- Create: `lib/services/bus_stop_cache_service.dart`
- Create: `test/services/bus_stop_cache_service_test.dart`

- [ ] **Step 1: Write bus stop cache service tests**

Create `test/services/bus_stop_cache_service_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:where_is_my_bus/models/bus_stop.dart';
import 'package:where_is_my_bus/services/bus_stop_cache_service.dart';
import 'package:where_is_my_bus/services/lta_api_service.dart';
import 'dart:math';

// Fake LTA API service for testing
class FakeLtaApiService extends LtaApiService {
  final List<BusStop> stopsToReturn;

  FakeLtaApiService(this.stopsToReturn) : super(apiKey: 'fake');

  @override
  Future<List<BusStop>> fetchAllBusStops() async => stopsToReturn;
}

void main() {
  group('BusStopCacheService', () {
    late Box<BusStop> box;

    setUp(() async {
      Hive.init('/tmp/hive_test_${DateTime.now().millisecondsSinceEpoch}');
      Hive.registerAdapter(BusStopAdapter());
      box = await Hive.openBox<BusStop>('bus_stops_test');
    });

    tearDown(() async {
      await box.clear();
      await box.close();
    });

    test('loadStops downloads and caches when box is empty', () async {
      final fakeStops = [
        BusStop(
          busStopCode: '01012',
          roadName: 'Victoria St',
          description: 'Hotel Grand Pacific',
          latitude: 1.29685,
          longitude: 103.853,
        ),
      ];
      final api = FakeLtaApiService(fakeStops);
      final service = BusStopCacheService(api: api, box: box);

      await service.loadStops();

      expect(box.length, 1);
      expect(box.get('01012')?.description, 'Hotel Grand Pacific');
    });

    test('getNearbyStops returns stops sorted by distance', () async {
      final stops = [
        BusStop(
          busStopCode: '01012',
          roadName: 'Victoria St',
          description: 'Far Stop',
          latitude: 1.300,
          longitude: 103.860,
        ),
        BusStop(
          busStopCode: '01013',
          roadName: 'Nearby Rd',
          description: 'Near Stop',
          latitude: 1.29690,
          longitude: 103.85310,
        ),
      ];

      for (final stop in stops) {
        await box.put(stop.busStopCode, stop);
      }

      final api = FakeLtaApiService([]);
      final service = BusStopCacheService(api: api, box: box);

      final nearby = service.getNearbyStops(1.29685, 103.853, radiusMeters: 5000);

      expect(nearby, hasLength(2));
      expect(nearby[0].busStopCode, '01013'); // Closer stop first
    });

    test('getStop returns cached stop by code', () async {
      final stop = BusStop(
        busStopCode: '01012',
        roadName: 'Victoria St',
        description: 'Hotel Grand Pacific',
        latitude: 1.29685,
        longitude: 103.853,
      );
      await box.put(stop.busStopCode, stop);

      final api = FakeLtaApiService([]);
      final service = BusStopCacheService(api: api, box: box);

      final result = service.getStop('01012');

      expect(result, isNotNull);
      expect(result!.description, 'Hotel Grand Pacific');
    });
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run:
```bash
flutter test test/services/bus_stop_cache_service_test.dart
```

Expected: FAIL — service doesn't exist.

- [ ] **Step 3: Implement bus stop cache service**

Create `lib/services/bus_stop_cache_service.dart`:

```dart
import 'dart:math';
import 'package:hive/hive.dart';
import '../models/bus_stop.dart';
import 'lta_api_service.dart';

class BusStopCacheService {
  final LtaApiService _api;
  final Box<BusStop> _box;

  BusStopCacheService({required LtaApiService api, required Box<BusStop> box})
      : _api = api,
        _box = box;

  bool get isEmpty => _box.isEmpty;

  Future<void> loadStops({bool force = false}) async {
    if (!force && _box.isNotEmpty) return;

    final stops = await _api.fetchAllBusStops();
    final entries = <String, BusStop>{};
    for (final stop in stops) {
      entries[stop.busStopCode] = stop;
    }
    await _box.putAll(entries);
  }

  BusStop? getStop(String busStopCode) => _box.get(busStopCode);

  List<BusStop> getNearbyStops(double lat, double lng,
      {double radiusMeters = 500}) {
    final stops = _box.values.where((stop) {
      final distance = _distanceMeters(lat, lng, stop.latitude, stop.longitude);
      return distance <= radiusMeters;
    }).toList();

    stops.sort((a, b) {
      final distA = _distanceMeters(lat, lng, a.latitude, a.longitude);
      final distB = _distanceMeters(lat, lng, b.latitude, b.longitude);
      return distA.compareTo(distB);
    });

    return stops;
  }

  /// Haversine distance in meters between two lat/lng points.
  static double _distanceMeters(
      double lat1, double lng1, double lat2, double lng2) {
    const earthRadius = 6371000.0;
    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLng / 2) *
            sin(dLng / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  static double _toRadians(double degrees) => degrees * pi / 180;

  /// Returns the distance in meters between a point and a bus stop.
  double distanceTo(double lat, double lng, BusStop stop) {
    return _distanceMeters(lat, lng, stop.latitude, stop.longitude);
  }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run:
```bash
flutter test test/services/bus_stop_cache_service_test.dart
```

Expected: All tests PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/services/bus_stop_cache_service.dart test/services/bus_stop_cache_service_test.dart
git commit -m "feat: add bus stop cache service with nearby stop lookup"
```

---

## Task 5: Favourites Service

**Files:**
- Create: `lib/services/favourites_service.dart`
- Create: `test/services/favourites_service_test.dart`

- [ ] **Step 1: Write favourites service tests**

Create `test/services/favourites_service_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:where_is_my_bus/models/favourite.dart';
import 'package:where_is_my_bus/services/favourites_service.dart';

void main() {
  group('FavouritesService', () {
    late Box<Favourite> box;
    late FavouritesService service;

    setUp(() async {
      Hive.init('/tmp/hive_test_fav_${DateTime.now().millisecondsSinceEpoch}');
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(FavouriteAdapter());
      }
      box = await Hive.openBox<Favourite>('favourites_test');
      service = FavouritesService(box: box);
    });

    tearDown(() async {
      await box.clear();
      await box.close();
    });

    test('add creates a new favourite', () async {
      await service.add(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
      );

      expect(service.all, hasLength(1));
      expect(service.all[0].serviceNo, '961');
    });

    test('remove deletes a favourite by key', () async {
      await service.add(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
      );

      await service.remove('44229', '961');

      expect(service.all, isEmpty);
    });

    test('isFavourite returns true for existing favourite', () async {
      await service.add(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
      );

      expect(service.isFavourite('44229', '961'), isTrue);
      expect(service.isFavourite('44229', '66'), isFalse);
    });

    test('toggle adds if not favourite, removes if favourite', () async {
      await service.toggle(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
      );
      expect(service.isFavourite('44229', '961'), isTrue);

      await service.toggle(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
      );
      expect(service.isFavourite('44229', '961'), isFalse);
    });

    test('all returns favourites sorted by sortOrder', () async {
      await service.add(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
      );
      await service.add(
        busStopCode: '01012',
        serviceNo: '15',
        stopDescription: 'Hotel Grand Pacific',
      );

      final all = service.all;
      expect(all[0].sortOrder, lessThan(all[1].sortOrder));
    });

    test('topFavourites returns up to 4 for quick actions', () async {
      for (var i = 0; i < 6; i++) {
        await service.add(
          busStopCode: '0000$i',
          serviceNo: '${100 + i}',
          stopDescription: 'Stop $i',
        );
      }

      expect(service.topFavourites(4), hasLength(4));
    });
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run:
```bash
flutter test test/services/favourites_service_test.dart
```

Expected: FAIL — service doesn't exist.

- [ ] **Step 3: Implement favourites service**

Create `lib/services/favourites_service.dart`:

```dart
import 'package:hive/hive.dart';
import '../models/favourite.dart';

class FavouritesService {
  final Box<Favourite> _box;

  FavouritesService({required Box<Favourite> box}) : _box = box;

  List<Favourite> get all {
    final favs = _box.values.toList();
    favs.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return favs;
  }

  List<Favourite> topFavourites(int count) {
    final favs = all;
    return favs.take(count).toList();
  }

  bool isFavourite(String busStopCode, String serviceNo) {
    final key = '${busStopCode}_$serviceNo';
    return _box.containsKey(key);
  }

  Future<void> add({
    required String busStopCode,
    required String serviceNo,
    required String stopDescription,
  }) async {
    final key = '${busStopCode}_$serviceNo';
    final fav = Favourite(
      busStopCode: busStopCode,
      serviceNo: serviceNo,
      stopDescription: stopDescription,
      sortOrder: _box.length,
    );
    await _box.put(key, fav);
  }

  Future<void> remove(String busStopCode, String serviceNo) async {
    final key = '${busStopCode}_$serviceNo';
    await _box.delete(key);
  }

  Future<void> toggle({
    required String busStopCode,
    required String serviceNo,
    required String stopDescription,
  }) async {
    if (isFavourite(busStopCode, serviceNo)) {
      await remove(busStopCode, serviceNo);
    } else {
      await add(
        busStopCode: busStopCode,
        serviceNo: serviceNo,
        stopDescription: stopDescription,
      );
    }
  }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run:
```bash
flutter test test/services/favourites_service_test.dart
```

Expected: All tests PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/services/favourites_service.dart test/services/favourites_service_test.dart
git commit -m "feat: add favourites service with toggle and quick action support"
```

---

## Task 6: Location Service

**Files:**
- Create: `lib/services/location_service.dart`
- Create: `test/services/location_service_test.dart`

- [ ] **Step 1: Write location service tests**

Create `test/services/location_service_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/services/location_service.dart';

void main() {
  group('LocationService', () {
    test('creates without error', () {
      final service = LocationService();
      expect(service, isNotNull);
    });
  });
}
```

Note: Geolocator requires platform channels that can't run in unit tests. We test it minimally here; real testing happens on device.

- [ ] **Step 2: Implement location service**

Create `lib/services/location_service.dart`:

```dart
import 'package:geolocator/geolocator.dart';

class LocationService {
  Future<Position> getCurrentPosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw LocationServiceDisabledException();
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw PermissionDeniedException('Location permission denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw PermissionDeniedException(
          'Location permissions are permanently denied');
    }

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }
}

class LocationServiceDisabledException implements Exception {
  @override
  String toString() => 'Location services are disabled.';
}

class PermissionDeniedException implements Exception {
  final String message;
  PermissionDeniedException(this.message);
  @override
  String toString() => message;
}
```

- [ ] **Step 3: Run tests**

Run:
```bash
flutter test test/services/location_service_test.dart
```

Expected: PASS.

- [ ] **Step 4: Commit**

```bash
git add lib/services/location_service.dart test/services/location_service_test.dart
git commit -m "feat: add location service for GPS positioning"
```

---

## Task 7: Providers (State Management)

**Files:**
- Create: `lib/providers/home_provider.dart`
- Create: `lib/providers/stop_detail_provider.dart`

- [ ] **Step 1: Implement HomeProvider**

Create `lib/providers/home_provider.dart`:

```dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/bus_arrival.dart';
import '../models/bus_stop.dart';
import '../models/favourite.dart';
import '../services/bus_stop_cache_service.dart';
import '../services/favourites_service.dart';
import '../services/location_service.dart';
import '../services/lta_api_service.dart';

class HomeProvider extends ChangeNotifier {
  final LtaApiService _api;
  final FavouritesService _favouritesService;
  final BusStopCacheService _busStopCache;
  final LocationService _locationService;

  // Favourites with their arrival data
  Map<String, List<BusArrival>> _favouriteArrivals = {};
  Map<String, List<BusArrival>> get favouriteArrivals => _favouriteArrivals;

  // Nearby stops
  List<BusStop> _nearbyStops = [];
  List<BusStop> get nearbyStops => _nearbyStops;

  // Current position for distance calculations
  double? _currentLat;
  double? _currentLng;
  double? get currentLat => _currentLat;
  double? get currentLng => _currentLng;

  // Loading states
  bool _isLoadingFavourites = false;
  bool get isLoadingFavourites => _isLoadingFavourites;

  bool _isLoadingNearby = false;
  bool get isLoadingNearby => _isLoadingNearby;

  // Error state
  String? _error;
  String? get error => _error;

  String? _locationError;
  String? get locationError => _locationError;

  Timer? _refreshTimer;

  HomeProvider({
    required LtaApiService api,
    required FavouritesService favouritesService,
    required BusStopCacheService busStopCache,
    required LocationService locationService,
  })  : _api = api,
        _favouritesService = favouritesService,
        _busStopCache = busStopCache,
        _locationService = locationService;

  List<Favourite> get favourites => _favouritesService.all;

  Future<void> init() async {
    await _busStopCache.loadStops();
    await refresh();
    _startAutoRefresh();
  }

  void _startAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => refreshFavouriteArrivals(),
    );
  }

  Future<void> refresh() async {
    await Future.wait([
      refreshFavouriteArrivals(),
      refreshNearbyStops(),
    ]);
  }

  Future<void> refreshFavouriteArrivals() async {
    final favs = _favouritesService.all;
    if (favs.isEmpty) {
      _favouriteArrivals = {};
      notifyListeners();
      return;
    }

    _isLoadingFavourites = true;
    _error = null;
    notifyListeners();

    try {
      final arrivals = <String, List<BusArrival>>{};
      // Group favourites by bus stop to minimize API calls
      final stopCodes = favs.map((f) => f.busStopCode).toSet();
      for (final stopCode in stopCodes) {
        arrivals[stopCode] = await _api.fetchBusArrivals(stopCode);
      }
      _favouriteArrivals = arrivals;
    } catch (e) {
      _error = 'Failed to load arrival times';
    } finally {
      _isLoadingFavourites = false;
      notifyListeners();
    }
  }

  Future<void> refreshNearbyStops() async {
    _isLoadingNearby = true;
    _locationError = null;
    notifyListeners();

    try {
      final position = await _locationService.getCurrentPosition();
      _currentLat = position.latitude;
      _currentLng = position.longitude;
      _nearbyStops = _busStopCache.getNearbyStops(
        position.latitude,
        position.longitude,
      );
    } on LocationServiceDisabledException {
      _locationError = 'Location services are disabled. Please enable GPS.';
    } on PermissionDeniedException {
      _locationError = 'Location permission denied. Please enable in Settings.';
    } catch (e) {
      _locationError = 'Unable to get your location';
    } finally {
      _isLoadingNearby = false;
      notifyListeners();
    }
  }

  BusArrival? getArrivalForFavourite(Favourite fav) {
    final arrivals = _favouriteArrivals[fav.busStopCode];
    if (arrivals == null) return null;
    return arrivals
        .cast<BusArrival?>()
        .firstWhere((a) => a!.serviceNo == fav.serviceNo, orElse: () => null);
  }

  double? distanceToStop(BusStop stop) {
    if (_currentLat == null || _currentLng == null) return null;
    return _busStopCache.distanceTo(_currentLat!, _currentLng!, stop);
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }
}
```

- [ ] **Step 2: Implement StopDetailProvider**

Create `lib/providers/stop_detail_provider.dart`:

```dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/bus_arrival.dart';
import '../services/favourites_service.dart';
import '../services/lta_api_service.dart';

class StopDetailProvider extends ChangeNotifier {
  final LtaApiService _api;
  final FavouritesService _favouritesService;
  final String busStopCode;
  final String stopDescription;

  List<BusArrival> _arrivals = [];
  List<BusArrival> get arrivals => _arrivals;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  DateTime? _lastUpdated;
  DateTime? get lastUpdated => _lastUpdated;

  Timer? _refreshTimer;

  StopDetailProvider({
    required LtaApiService api,
    required FavouritesService favouritesService,
    required this.busStopCode,
    required this.stopDescription,
  })  : _api = api,
        _favouritesService = favouritesService;

  Future<void> init() async {
    await refresh();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => refresh(),
    );
  }

  Future<void> refresh() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _arrivals = await _api.fetchBusArrivals(busStopCode);
      _lastUpdated = DateTime.now();
    } catch (e) {
      _error = 'Failed to load arrival times';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  bool isFavourite(String serviceNo) {
    return _favouritesService.isFavourite(busStopCode, serviceNo);
  }

  Future<void> toggleFavourite(String serviceNo) async {
    await _favouritesService.toggle(
      busStopCode: busStopCode,
      serviceNo: serviceNo,
      stopDescription: stopDescription,
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }
}
```

- [ ] **Step 3: Verify compilation**

Run:
```bash
flutter analyze lib/providers/
```

Expected: No issues.

- [ ] **Step 4: Commit**

```bash
git add lib/providers/
git commit -m "feat: add HomeProvider and StopDetailProvider for state management"
```

---

## Task 8: Reusable Widgets

**Files:**
- Create: `lib/widgets/arrival_time_text.dart`
- Create: `lib/widgets/load_indicator.dart`
- Create: `lib/widgets/empty_state.dart`
- Create: `lib/widgets/favourite_tile.dart`
- Create: `lib/widgets/nearby_stop_tile.dart`
- Create: `lib/widgets/bus_arrival_tile.dart`

- [ ] **Step 1: Implement arrival_time_text.dart**

Create `lib/widgets/arrival_time_text.dart`:

```dart
import 'package:flutter/material.dart';
import '../models/bus_arrival.dart';

class ArrivalTimeText extends StatelessWidget {
  final ArrivalInfo? arrival;

  const ArrivalTimeText({super.key, required this.arrival});

  @override
  Widget build(BuildContext context) {
    if (arrival == null) {
      return const Text('-', style: TextStyle(color: Colors.grey));
    }

    final mins = arrival!.minutesAway;
    final color = mins <= 0
        ? Colors.green
        : mins <= 5
            ? Colors.green
            : mins <= 10
                ? Colors.orange
                : Colors.black87;

    return Text(
      arrival!.displayText,
      style: TextStyle(
        color: color,
        fontWeight: mins <= 5 ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }
}
```

- [ ] **Step 2: Implement load_indicator.dart**

Create `lib/widgets/load_indicator.dart`:

```dart
import 'package:flutter/material.dart';
import '../models/bus_arrival.dart';

class LoadIndicator extends StatelessWidget {
  final ArrivalInfo arrival;

  const LoadIndicator({super.key, required this.arrival});

  @override
  Widget build(BuildContext context) {
    return Text(
      '${arrival.typeShort} · ${arrival.loadDescription}',
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.grey[600],
          ),
    );
  }
}
```

- [ ] **Step 3: Implement empty_state.dart**

Create `lib/widgets/empty_state.dart`:

```dart
import 'package:flutter/material.dart';

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;

  const EmptyState({super.key, required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Implement favourite_tile.dart**

Create `lib/widgets/favourite_tile.dart`:

```dart
import 'package:flutter/material.dart';
import '../models/bus_arrival.dart';
import '../models/favourite.dart';
import 'arrival_time_text.dart';

class FavouriteTile extends StatelessWidget {
  final Favourite favourite;
  final BusArrival? arrival;
  final VoidCallback onTap;

  const FavouriteTile({
    super.key,
    required this.favourite,
    this.arrival,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.blue,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(
            favourite.serviceNo,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
        title: Text(favourite.stopDescription),
        subtitle: arrival?.nextBus != null
            ? Text(
                '${arrival!.nextBus!.typeShort} · ${arrival!.nextBus!.loadDescription}',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              )
            : null,
        trailing: arrival != null
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ArrivalTimeText(arrival: arrival?.nextBus),
                  if (arrival?.nextBus2 != null) ...[
                    Text(', ', style: TextStyle(color: Colors.grey[400])),
                    ArrivalTimeText(arrival: arrival?.nextBus2),
                  ],
                  if (arrival?.nextBus3 != null) ...[
                    Text(', ', style: TextStyle(color: Colors.grey[400])),
                    ArrivalTimeText(arrival: arrival?.nextBus3),
                  ],
                ],
              )
            : const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
      ),
    );
  }
}
```

- [ ] **Step 5: Implement nearby_stop_tile.dart**

Create `lib/widgets/nearby_stop_tile.dart`:

```dart
import 'package:flutter/material.dart';
import '../models/bus_stop.dart';

class NearbyStopTile extends StatelessWidget {
  final BusStop stop;
  final double? distanceMeters;
  final VoidCallback onTap;

  const NearbyStopTile({
    super.key,
    required this.stop,
    this.distanceMeters,
    required this.onTap,
  });

  String get _distanceText {
    if (distanceMeters == null) return '';
    if (distanceMeters! < 1000) {
      return '${distanceMeters!.round()}m';
    }
    return '${(distanceMeters! / 1000).toStringAsFixed(1)}km';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: Colors.orange[100],
          child: Icon(Icons.directions_bus, color: Colors.orange[700]),
        ),
        title: Text(stop.description),
        subtitle: Text(
          '${stop.busStopCode} · ${stop.roadName}',
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        trailing: distanceMeters != null
            ? Text(
                _distanceText,
                style: TextStyle(color: Colors.grey[500], fontSize: 13),
              )
            : null,
      ),
    );
  }
}
```

- [ ] **Step 6: Implement bus_arrival_tile.dart**

Create `lib/widgets/bus_arrival_tile.dart`:

```dart
import 'package:flutter/material.dart';
import '../models/bus_arrival.dart';
import 'arrival_time_text.dart';
import 'load_indicator.dart';

class BusArrivalTile extends StatelessWidget {
  final BusArrival arrival;
  final bool isFavourite;
  final VoidCallback onToggleFavourite;

  const BusArrivalTile({
    super.key,
    required this.arrival,
    required this.isFavourite,
    required this.onToggleFavourite,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // Bus number badge
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.blue,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Text(
                arrival.serviceNo,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Arrival times and info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ArrivalTimeText(arrival: arrival.nextBus),
                      if (arrival.nextBus2 != null) ...[
                        Text(' · ', style: TextStyle(color: Colors.grey[400])),
                        ArrivalTimeText(arrival: arrival.nextBus2),
                      ],
                      if (arrival.nextBus3 != null) ...[
                        Text(' · ', style: TextStyle(color: Colors.grey[400])),
                        ArrivalTimeText(arrival: arrival.nextBus3),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (arrival.nextBus != null)
                    LoadIndicator(arrival: arrival.nextBus!),
                ],
              ),
            ),
            // Favourite toggle
            IconButton(
              icon: Icon(
                isFavourite ? Icons.favorite : Icons.favorite_border,
                color: isFavourite ? Colors.red : Colors.grey,
              ),
              onPressed: onToggleFavourite,
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 7: Verify compilation**

Run:
```bash
flutter analyze lib/widgets/
```

Expected: No issues.

- [ ] **Step 8: Commit**

```bash
git add lib/widgets/
git commit -m "feat: add reusable UI widgets for bus arrivals and stops"
```

---

## Task 9: Home Screen

**Files:**
- Create: `lib/screens/home_screen.dart`

- [ ] **Step 1: Implement Home Screen**

Create `lib/screens/home_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/home_provider.dart';
import '../widgets/empty_state.dart';
import '../widgets/favourite_tile.dart';
import '../widgets/nearby_stop_tile.dart';
import 'stop_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HomeProvider>().init();
    });
  }

  void _navigateToStopDetail(String busStopCode, String description) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StopDetailScreen(
          busStopCode: busStopCode,
          stopDescription: description,
        ),
      ),
    ).then((_) {
      // Refresh after returning from stop detail (favourites may have changed)
      context.read<HomeProvider>().refreshFavouriteArrivals();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Where Is My Bus'),
        elevation: 0,
      ),
      body: Consumer<HomeProvider>(
        builder: (context, provider, _) {
          return RefreshIndicator(
            onRefresh: provider.refresh,
            child: CustomScrollView(
              slivers: [
                // Favourites section header
                const SliverToBoxAdapter(
                  child: _SectionHeader(
                    icon: Icons.star,
                    title: 'Favourites',
                    color: Colors.blue,
                  ),
                ),

                // Favourites list
                if (provider.favourites.isEmpty)
                  const SliverToBoxAdapter(
                    child: EmptyState(
                      icon: Icons.star_border,
                      message:
                          'No favourites yet.\nTap a bus at any stop to add it.',
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final fav = provider.favourites[index];
                        final arrival = provider.getArrivalForFavourite(fav);
                        return FavouriteTile(
                          favourite: fav,
                          arrival: arrival,
                          onTap: () => _navigateToStopDetail(
                            fav.busStopCode,
                            fav.stopDescription,
                          ),
                        );
                      },
                      childCount: provider.favourites.length,
                    ),
                  ),

                // Nearby stops section header
                const SliverToBoxAdapter(
                  child: _SectionHeader(
                    icon: Icons.location_on,
                    title: 'Nearby Stops',
                    color: Colors.orange,
                  ),
                ),

                // Nearby stops list
                if (provider.locationError != null)
                  SliverToBoxAdapter(
                    child: EmptyState(
                      icon: Icons.location_off,
                      message: provider.locationError!,
                    ),
                  )
                else if (provider.isLoadingNearby)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  )
                else if (provider.nearbyStops.isEmpty)
                  const SliverToBoxAdapter(
                    child: EmptyState(
                      icon: Icons.location_searching,
                      message: 'No bus stops within 500m.',
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final stop = provider.nearbyStops[index];
                        final distance = provider.distanceToStop(stop);
                        return NearbyStopTile(
                          stop: stop,
                          distanceMeters: distance,
                          onTap: () => _navigateToStopDetail(
                            stop.busStopCode,
                            stop.description,
                          ),
                        );
                      },
                      childCount: provider.nearbyStops.length,
                    ),
                  ),

                // Bottom padding
                const SliverToBoxAdapter(
                  child: SizedBox(height: 32),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Verify compilation**

Run:
```bash
flutter analyze lib/screens/home_screen.dart
```

Expected: No issues.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/home_screen.dart
git commit -m "feat: add home screen with favourites and nearby stops"
```

---

## Task 10: Stop Detail Screen

**Files:**
- Create: `lib/screens/stop_detail_screen.dart`

- [ ] **Step 1: Implement Stop Detail Screen**

Create `lib/screens/stop_detail_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/stop_detail_provider.dart';
import '../services/favourites_service.dart';
import '../services/lta_api_service.dart';
import '../widgets/bus_arrival_tile.dart';
import '../widgets/empty_state.dart';
import 'package:intl/intl.dart';

class StopDetailScreen extends StatelessWidget {
  final String busStopCode;
  final String stopDescription;

  const StopDetailScreen({
    super.key,
    required this.busStopCode,
    required this.stopDescription,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => StopDetailProvider(
        api: context.read<LtaApiService>(),
        favouritesService: context.read<FavouritesService>(),
        busStopCode: busStopCode,
        stopDescription: stopDescription,
      )..init(),
      child: _StopDetailBody(
        busStopCode: busStopCode,
        stopDescription: stopDescription,
      ),
    );
  }
}

class _StopDetailBody extends StatelessWidget {
  final String busStopCode;
  final String stopDescription;

  const _StopDetailBody({
    required this.busStopCode,
    required this.stopDescription,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(stopDescription, style: const TextStyle(fontSize: 16)),
            Text(
              busStopCode,
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
        elevation: 0,
      ),
      body: Consumer<StopDetailProvider>(
        builder: (context, provider, _) {
          return RefreshIndicator(
            onRefresh: provider.refresh,
            child: Column(
              children: [
                // Last updated indicator
                if (provider.lastUpdated != null)
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                    color: Colors.grey[100],
                    child: Text(
                      'Last updated: ${DateFormat('h:mm a').format(provider.lastUpdated!)}',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                    ),
                  ),

                // Content
                Expanded(
                  child: _buildContent(provider),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildContent(StopDetailProvider provider) {
    if (provider.isLoading && provider.arrivals.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.error != null && provider.arrivals.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EmptyState(
              icon: Icons.error_outline,
              message: provider.error!,
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: provider.refresh,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (provider.arrivals.isEmpty) {
      return const EmptyState(
        icon: Icons.directions_bus,
        message: 'No bus services at this stop.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: provider.arrivals.length,
      itemBuilder: (context, index) {
        final arrival = provider.arrivals[index];
        return BusArrivalTile(
          arrival: arrival,
          isFavourite: provider.isFavourite(arrival.serviceNo),
          onToggleFavourite: () =>
              provider.toggleFavourite(arrival.serviceNo),
        );
      },
    );
  }
}
```

- [ ] **Step 2: Verify compilation**

Run:
```bash
flutter analyze lib/screens/stop_detail_screen.dart
```

Expected: No issues.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/stop_detail_screen.dart
git commit -m "feat: add stop detail screen with arrival times and favourite toggle"
```

---

## Task 11: App Entry Point & Routing

**Files:**
- Create: `lib/app.dart`
- Modify: `lib/main.dart`

- [ ] **Step 1: Implement app.dart with quick actions**

Create `lib/app.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quick_actions/quick_actions.dart';
import 'providers/home_provider.dart';
import 'screens/home_screen.dart';
import 'screens/stop_detail_screen.dart';
import 'services/favourites_service.dart';

class WhereIsMyBusApp extends StatefulWidget {
  const WhereIsMyBusApp({super.key});

  @override
  State<WhereIsMyBusApp> createState() => _WhereIsMyBusAppState();
}

class _WhereIsMyBusAppState extends State<WhereIsMyBusApp>
    with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final QuickActions _quickActions = const QuickActions();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setupQuickActions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _updateQuickActionItems();
    }
  }

  void _setupQuickActions() {
    _quickActions.initialize((type) {
      // type format: "busStopCode_serviceNo"
      final parts = type.split('_');
      if (parts.length >= 2) {
        final busStopCode = parts[0];
        final serviceNo = parts.sublist(1).join('_');
        final favs = context.read<FavouritesService>();
        // Find the stop description from favourites
        final fav = favs.all.cast().firstWhere(
              (f) => f.busStopCode == busStopCode && f.serviceNo == serviceNo,
              orElse: () => null,
            );
        final description = fav?.stopDescription ?? busStopCode;
        _navigatorKey.currentState?.push(
          MaterialPageRoute(
            builder: (_) => StopDetailScreen(
              busStopCode: busStopCode,
              stopDescription: description,
            ),
          ),
        );
      }
    });
    _updateQuickActionItems();
  }

  void _updateQuickActionItems() {
    final favs = context.read<FavouritesService>().topFavourites(4);
    _quickActions.setShortcutItems(
      favs
          .map((f) => ShortcutItem(
                type: '${f.busStopCode}_${f.serviceNo}',
                localizedTitle: '${f.serviceNo} @ ${f.stopDescription}',
                icon: 'bus_icon',
              ))
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Where Is My Bus',
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.grey[50],
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.grey[50],
          foregroundColor: Colors.black87,
        ),
        cardTheme: CardTheme(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey[200]!),
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
```

- [ ] **Step 2: Implement main.dart**

Replace `lib/main.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'models/bus_stop.dart';
import 'models/favourite.dart';
import 'providers/home_provider.dart';
import 'services/bus_stop_cache_service.dart';
import 'services/favourites_service.dart';
import 'services/location_service.dart';
import 'services/lta_api_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive
  await Hive.initFlutter();
  Hive.registerAdapter(BusStopAdapter());
  Hive.registerAdapter(FavouriteAdapter());

  final busStopsBox = await Hive.openBox<BusStop>('bus_stops');
  final favouritesBox = await Hive.openBox<Favourite>('favourites');

  // Initialize services
  // TODO: Replace with your LTA DataMall API key
  const apiKey = String.fromEnvironment('LTA_API_KEY', defaultValue: '');
  final api = LtaApiService(apiKey: apiKey);
  final busStopCache = BusStopCacheService(api: api, box: busStopsBox);
  final favouritesService = FavouritesService(box: favouritesBox);
  final locationService = LocationService();

  runApp(
    MultiProvider(
      providers: [
        Provider.value(value: api),
        Provider.value(value: favouritesService),
        Provider.value(value: busStopCache),
        Provider.value(value: locationService),
        ChangeNotifierProvider(
          create: (_) => HomeProvider(
            api: api,
            favouritesService: favouritesService,
            busStopCache: busStopCache,
            locationService: locationService,
          ),
        ),
      ],
      child: const WhereIsMyBusApp(),
    ),
  );
}
```

- [ ] **Step 3: Verify full app compiles**

Run:
```bash
flutter analyze
```

Expected: No issues (or only info-level hints).

- [ ] **Step 4: Commit**

```bash
git add lib/main.dart lib/app.dart
git commit -m "feat: add app entry point with providers, Hive init, and quick actions"
```

---

## Task 12: Run All Tests & Final Verification

**Files:** No new files.

- [ ] **Step 1: Run all tests**

Run:
```bash
flutter test
```

Expected: All tests PASS.

- [ ] **Step 2: Run full static analysis**

Run:
```bash
flutter analyze
```

Expected: No errors.

- [ ] **Step 3: Verify app builds for target platform**

Run:
```bash
flutter build apk --debug --dart-define=LTA_API_KEY=test 2>&1 | tail -5
```

Expected: Build succeeds (or check iOS with `flutter build ios --debug --no-codesign`).

- [ ] **Step 4: Commit .gitignore updates and any remaining files**

```bash
git add -A
git status
# If there are uncommitted files:
git commit -m "chore: add gitignore and final cleanup"
```

---

## Running the App

Pass your LTA DataMall API key at build time:

```bash
# Debug run
flutter run --dart-define=LTA_API_KEY=your_api_key_here

# Release build
flutter build apk --dart-define=LTA_API_KEY=your_api_key_here
```

Register for a free API key at https://datamall.lta.gov.sg/content/datamall/en/request-for-api.html
