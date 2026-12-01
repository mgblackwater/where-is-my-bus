import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:where_is_my_bus/models/bus_stop.dart';
import 'package:where_is_my_bus/services/bus_stop_cache_service.dart';
import 'package:where_is_my_bus/services/lta_api_service.dart';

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
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(BusStopAdapter());
      }
      box = await Hive.openBox<BusStop>(
        'bus_stops_test_${DateTime.now().millisecondsSinceEpoch}',
      );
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
      final service = BusStopCacheService(api: api, box: box);

      final result = service.getStop('01012');

      expect(result, isNotNull);
      expect(result!.description, 'Hotel Grand Pacific');
    });
  });
}
