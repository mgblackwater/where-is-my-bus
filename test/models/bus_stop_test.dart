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
