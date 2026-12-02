import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:where_is_my_bus/models/bus_stop.dart';
import 'package:where_is_my_bus/services/bus_stop_cache_service.dart';
import 'package:where_is_my_bus/services/lta_api_service.dart';

class FakeLtaApiService extends LtaApiService {
  final List<BusStop> stopsToReturn;
  final bool fail;
  int calls = 0;

  FakeLtaApiService(this.stopsToReturn, {this.fail = false})
    : super(apiKey: 'fake');

  @override
  Future<List<BusStop>> fetchAllBusStops() async {
    calls++;
    if (fail) throw Exception('LTA down');
    return stopsToReturn;
  }
}

BusStop _stop(String code, String description) => BusStop(
  busStopCode: code,
  roadName: 'Some Rd',
  description: description,
  latitude: 1.3,
  longitude: 103.8,
);

void main() {
  group('BusStopCacheService', () {
    late Box<BusStop> box;
    late Box<dynamic> meta;

    setUp(() async {
      Hive.init('/tmp/hive_test_${DateTime.now().millisecondsSinceEpoch}');
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(BusStopAdapter());
      }
      box = await Hive.openBox<BusStop>(
        'bus_stops_test_${DateTime.now().millisecondsSinceEpoch}',
      );
      meta = await Hive.openBox<dynamic>(
        'meta_test_${DateTime.now().millisecondsSinceEpoch}',
      );
    });

    tearDown(() async {
      await box.clear();
      await box.close();
      await meta.clear();
      await meta.close();
    });

    test('first load records fetchedAt', () async {
      final now = DateTime(2026, 12, 1, 8);
      final service = BusStopCacheService(
        api: FakeLtaApiService([_stop('01012', 'A')]),
        box: box,
        metaBox: meta,
      );

      await service.loadStops(now: now);

      expect(service.fetchedAt, now);
      expect(service.all.map((s) => s.busStopCode), ['01012']);
    });

    test('refreshes when older than 7 days, not before', () async {
      final fetched = DateTime(2026, 12, 1, 8);
      await box.put('01012', _stop('01012', 'Old'));
      await box.put('99999', _stop('99999', 'Removed stop'));
      await meta.put(
        BusStopCacheService.fetchedAtKey,
        fetched.millisecondsSinceEpoch,
      );
      final api = FakeLtaApiService([
        _stop('01012', 'New'),
        _stop('01013', 'Added'),
      ]);
      final service = BusStopCacheService(api: api, box: box, metaBox: meta);

      await service.loadStops(now: fetched.add(const Duration(days: 6)));
      await service.pendingRefresh;
      expect(api.calls, 0);
      expect(box.get('01012')!.description, 'Old');

      final later = fetched.add(const Duration(days: 7, minutes: 1));
      await service.loadStops(now: later);
      await service.pendingRefresh;
      expect(api.calls, 1);
      expect(box.get('01012')!.description, 'New');
      expect(box.get('01013'), isNotNull);
      expect(box.get('99999'), isNull);
      expect(service.fetchedAt, later);
    });

    test('v1 cache with no fetchedAt refreshes in the background', () async {
      await box.put('01012', _stop('01012', 'Old'));
      final api = FakeLtaApiService([_stop('01012', 'New')]);
      final service = BusStopCacheService(api: api, box: box, metaBox: meta);

      await service.loadStops(now: DateTime(2026, 12, 1));
      await service.pendingRefresh;

      expect(api.calls, 1);
      expect(box.get('01012')!.description, 'New');
    });

    test('failed refresh keeps the old list', () async {
      final fetched = DateTime(2026, 11, 1);
      await box.put('01012', _stop('01012', 'Old'));
      await meta.put(
        BusStopCacheService.fetchedAtKey,
        fetched.millisecondsSinceEpoch,
      );
      final api = FakeLtaApiService([], fail: true);
      final service = BusStopCacheService(api: api, box: box, metaBox: meta);

      await service.loadStops(now: DateTime(2026, 12, 1));
      await service.pendingRefresh;

      expect(api.calls, 1);
      expect(box.get('01012')!.description, 'Old');
      expect(service.fetchedAt, fetched);
    });

    test('empty refresh result keeps the old list', () async {
      await box.put('01012', _stop('01012', 'Old'));
      final api = FakeLtaApiService([]);
      final service = BusStopCacheService(api: api, box: box, metaBox: meta);

      await service.loadStops(now: DateTime(2026, 12, 1));
      await service.pendingRefresh;

      expect(box.get('01012')!.description, 'Old');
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
      final service = BusStopCacheService(api: api, box: box, metaBox: meta);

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
      final service = BusStopCacheService(api: api, box: box, metaBox: meta);

      final nearby = service.getNearbyStops(
        1.29685,
        103.853,
        radiusMeters: 5000,
      );

      expect(nearby, hasLength(2));
      expect(nearby[0].busStopCode, '01013');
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
      final service = BusStopCacheService(api: api, box: box, metaBox: meta);

      final result = service.getStop('01012');

      expect(result, isNotNull);
      expect(result!.description, 'Hotel Grand Pacific');
    });
  });
}
