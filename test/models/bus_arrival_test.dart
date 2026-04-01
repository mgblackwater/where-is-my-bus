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
  });
}
