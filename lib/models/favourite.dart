import 'package:hive/hive.dart';

class Favourite {
  final String busStopCode;
  final String serviceNo;
  final String stopDescription;
  int sortOrder;

  Favourite({
    required this.busStopCode,
    required this.serviceNo,
    required this.stopDescription,
    required this.sortOrder,
  });

  String get key => '${busStopCode}_$serviceNo';
}

class FavouriteAdapter extends TypeAdapter<Favourite> {
  @override
  final int typeId = 1;

  @override
  Favourite read(BinaryReader reader) {
    return Favourite(
      busStopCode: reader.read() as String,
      serviceNo: reader.read() as String,
      stopDescription: reader.read() as String,
      sortOrder: reader.read() as int,
    );
  }

  @override
  void write(BinaryWriter writer, Favourite obj) {
    writer.write(obj.busStopCode);
    writer.write(obj.serviceNo);
    writer.write(obj.stopDescription);
    writer.write(obj.sortOrder);
  }
}
