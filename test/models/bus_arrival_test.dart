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
    Map<String, dynamic> bus({
      Object? monitored = 1,
      Object? lat = '1.3154',
      Object? lng = '103.7649',
      String feature = 'WAB',
    }) => {
      'OriginCode': '77009',
      'DestinationCode': '77009',
      'EstimatedArrival': '2026-12-01T08:00:00+08:00',
      'Monitored': ?monitored,
      'Latitude': ?lat,
      'Longitude': ?lng,
      'VisitNumber': '1',
      'Load': 'SEA',
      'Feature': feature,
      'Type': 'SD',
    };

    test('Monitored 1 with lat/lng is live', () {
      final info = ArrivalInfo.fromJson(bus());
      expect(info.monitored, isTrue);
      expect(info.lat, 1.3154);
      expect(info.lng, 103.7649);
      expect(info.isLive, isTrue);
    });

    test('Monitored 0 is scheduled', () {
      final info = ArrivalInfo.fromJson(bus(monitored: 0));
      expect(info.monitored, isFalse);
      expect(info.isLive, isFalse);
    });

    test('missing or zero fields are treated as scheduled', () {
      for (final json in [
        bus(monitored: null),
        bus(lat: null, lng: null),
        bus(lat: '', lng: ''),
        bus(lat: '0', lng: '0'),
        bus(lat: '0.0', lng: '0.0'),
        bus(lat: 0, lng: 0),
        bus(lat: '1.3', lng: '0'),
        bus(lat: 'abc', lng: '103.7'),
      ]) {
        final info = ArrivalInfo.fromJson(json);
        expect(info.isLive, isFalse, reason: '$json');
      }
      expect(ArrivalInfo.fromJson(bus(lat: '', lng: '')).lat, isNull);
      expect(ArrivalInfo.fromJson(bus(lat: '0', lng: '0')).lng, isNull);
    });

    test('WAB sets wheelchair', () {
      expect(ArrivalInfo.fromJson(bus()).wheelchair, isTrue);
      expect(ArrivalInfo.fromJson(bus(feature: '')).wheelchair, isFalse);
    });
  });
}
