import 'package:hive/hive.dart';

/// One stop on one direction of a bus service (LTA `BusRoutes`).
/// First/last bus times are 'HHmm' or '-'.
class BusRouteStop {
  final String serviceNo;
  final String operator;
  final int direction;
  final int stopSequence;
  final String busStopCode;
  final double distanceKm;
  final String wdFirst;
  final String wdLast;
  final String satFirst;
  final String satLast;
  final String sunFirst;
  final String sunLast;

  const BusRouteStop({
    required this.serviceNo,
    required this.operator,
    required this.direction,
    required this.stopSequence,
    required this.busStopCode,
    required this.distanceKm,
    required this.wdFirst,
    required this.wdLast,
    required this.satFirst,
    required this.satLast,
    required this.sunFirst,
    required this.sunLast,
  });

  factory BusRouteStop.fromJson(Map<String, dynamic> json) {
    String time(String key) {
      final v = (json[key] as String?)?.trim() ?? '';
      return v.isEmpty ? '-' : v;
    }

    return BusRouteStop(
      serviceNo: (json['ServiceNo'] as String).trim(),
      operator: json['Operator'] as String? ?? '',
      direction: (json['Direction'] as num).toInt(),
      stopSequence: (json['StopSequence'] as num).toInt(),
      busStopCode: json['BusStopCode'] as String,
      distanceKm: (json['Distance'] as num?)?.toDouble() ?? 0,
      wdFirst: time('WD_FirstBus'),
      wdLast: time('WD_LastBus'),
      satFirst: time('SAT_FirstBus'),
      satLast: time('SAT_LastBus'),
      sunFirst: time('SUN_FirstBus'),
      sunLast: time('SUN_LastBus'),
    );
  }
}

class BusRouteStopAdapter extends TypeAdapter<BusRouteStop> {
  @override
  final int typeId = 2;

  @override
  BusRouteStop read(BinaryReader reader) => BusRouteStop(
    serviceNo: reader.readString(),
    operator: reader.readString(),
    direction: reader.readInt(),
    stopSequence: reader.readInt(),
    busStopCode: reader.readString(),
    distanceKm: reader.readDouble(),
    wdFirst: reader.readString(),
    wdLast: reader.readString(),
    satFirst: reader.readString(),
    satLast: reader.readString(),
    sunFirst: reader.readString(),
    sunLast: reader.readString(),
  );

  @override
  void write(BinaryWriter writer, BusRouteStop obj) {
    writer
      ..writeString(obj.serviceNo)
      ..writeString(obj.operator)
      ..writeInt(obj.direction)
      ..writeInt(obj.stopSequence)
      ..writeString(obj.busStopCode)
      ..writeDouble(obj.distanceKm)
      ..writeString(obj.wdFirst)
      ..writeString(obj.wdLast)
      ..writeString(obj.satFirst)
      ..writeString(obj.satLast)
      ..writeString(obj.sunFirst)
      ..writeString(obj.sunLast);
  }
}
