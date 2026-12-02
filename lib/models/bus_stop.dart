import 'package:hive/hive.dart';

class BusStop {
  final String busStopCode;
  final String roadName;
  final String description;
  final double latitude;
  final double longitude;

  BusStop({
    required this.busStopCode,
    this.roadName = '',
    required this.description,
    required this.latitude,
    required this.longitude,
  });

  factory BusStop.fromJson(Map<String, dynamic> json) {
    return BusStop(
      busStopCode: json['BusStopCode'] as String,
      roadName: json['RoadName'] as String? ?? '',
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

class BusStopAdapter extends TypeAdapter<BusStop> {
  @override
  final int typeId = 0;

  @override
  BusStop read(BinaryReader reader) {
    return BusStop(
      busStopCode: reader.read() as String,
      roadName: reader.read() as String,
      description: reader.read() as String,
      latitude: reader.read() as double,
      longitude: reader.read() as double,
    );
  }

  @override
  void write(BinaryWriter writer, BusStop obj) {
    writer.write(obj.busStopCode);
    writer.write(obj.roadName);
    writer.write(obj.description);
    writer.write(obj.latitude);
    writer.write(obj.longitude);
  }
}
