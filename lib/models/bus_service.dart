import 'package:hive/hive.dart';

/// One direction of a bus service (LTA `BusServices`).
class BusService {
  final String serviceNo;
  final String operator;
  final String category;
  final int direction;
  final String originCode;
  final String destinationCode;

  const BusService({
    required this.serviceNo,
    required this.operator,
    required this.category,
    required this.direction,
    required this.originCode,
    required this.destinationCode,
  });

  factory BusService.fromJson(Map<String, dynamic> json) => BusService(
    serviceNo: (json['ServiceNo'] as String).trim(),
    operator: json['Operator'] as String? ?? '',
    category: json['Category'] as String? ?? '',
    direction: (json['Direction'] as num).toInt(),
    originCode: json['OriginCode'] as String? ?? '',
    destinationCode: json['DestinationCode'] as String? ?? '',
  );
}

class BusServiceAdapter extends TypeAdapter<BusService> {
  @override
  final int typeId = 3;

  @override
  BusService read(BinaryReader reader) => BusService(
    serviceNo: reader.readString(),
    operator: reader.readString(),
    category: reader.readString(),
    direction: reader.readInt(),
    originCode: reader.readString(),
    destinationCode: reader.readString(),
  );

  @override
  void write(BinaryWriter writer, BusService obj) {
    writer
      ..writeString(obj.serviceNo)
      ..writeString(obj.operator)
      ..writeString(obj.category)
      ..writeInt(obj.direction)
      ..writeString(obj.originCode)
      ..writeString(obj.destinationCode);
  }
}
