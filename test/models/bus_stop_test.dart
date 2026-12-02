import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:where_is_my_bus/models/bus_stop.dart';

/// A frozen copy of the v1.0 adapter (typeId 0, five fields), used to write
/// the bytes a v1 install has on disk.
class _V1BusStopAdapter extends TypeAdapter<BusStop> {
  @override
  final int typeId = 0;

  @override
  BusStop read(BinaryReader reader) => throw UnimplementedError();

  @override
  void write(BinaryWriter writer, BusStop obj) {
    writer.write(obj.busStopCode);
    writer.write(obj.roadName);
    writer.write(obj.description);
    writer.write(obj.latitude);
    writer.write(obj.longitude);
  }
}

void main() {
  test('v1 BusStop bytes still load', () async {
    final dir = await Directory.systemTemp.createTemp('bus_stop_v1');
    Hive.init(dir.path);
    Hive.registerAdapter(_V1BusStopAdapter(), override: true);
    var box = await Hive.openBox<BusStop>('v1_stops');
    await box.put(
      '01012',
      BusStop(
        busStopCode: '01012',
        roadName: 'Victoria St',
        description: 'Hotel Grand Pacific',
        latitude: 1.29685,
        longitude: 103.853,
      ),
    );
    await box.close();

    Hive.registerAdapter(BusStopAdapter(), override: true);
    box = await Hive.openBox<BusStop>('v1_stops');
    final stop = box.get('01012')!;
    expect(stop.busStopCode, '01012');
    expect(stop.roadName, 'Victoria St');
    expect(stop.description, 'Hotel Grand Pacific');
    expect(stop.latitude, 1.29685);
    expect(stop.longitude, 103.853);
    await box.close();
  });

  test('roadName defaults to empty and tolerates a missing RoadName', () {
    final stop = BusStop.fromJson({
      'BusStopCode': '01012',
      'Description': 'Hotel Grand Pacific',
      'Latitude': 1.29685,
      'Longitude': 103.853,
    });
    expect(stop.roadName, '');
    expect(
      BusStop(
        busStopCode: 'x',
        description: 'y',
        latitude: 0,
        longitude: 0,
      ).roadName,
      '',
    );
  });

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
