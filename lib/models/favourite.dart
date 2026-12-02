import 'package:hive/hive.dart';

/// "Going out" or "Coming back" (spec F3).
enum FavGroup { goingOut, comingBack }

class Favourite {
  final String busStopCode;
  final String serviceNo;
  final String stopDescription;
  int sortOrder;

  /// Your own name for this favourite, at most 30 characters.
  String? customName;
  FavGroup? group;

  Favourite({
    required this.busStopCode,
    required this.serviceNo,
    required this.stopDescription,
    required this.sortOrder,
    this.customName,
    this.group,
  });

  String get key => '${busStopCode}_$serviceNo';

  /// The custom name when set, otherwise the stop's name.
  String get displayName =>
      customName?.trim().isNotEmpty == true ? customName! : stopDescription;
}

/// v1 wrote 4 fields; v2 adds customName and group. Old records still load.
class FavouriteAdapter extends TypeAdapter<Favourite> {
  @override
  final int typeId = 1;

  @override
  Favourite read(BinaryReader reader) {
    final fav = Favourite(
      busStopCode: reader.read() as String,
      serviceNo: reader.read() as String,
      stopDescription: reader.read() as String,
      sortOrder: reader.read() as int,
    );
    if (reader.availableBytes > 0) {
      fav.customName = reader.read() as String?;
      final group = reader.read() as int?;
      fav.group = group != null && group >= 0 && group < FavGroup.values.length
          ? FavGroup.values[group]
          : null;
    }
    return fav;
  }

  @override
  void write(BinaryWriter writer, Favourite obj) {
    writer.write(obj.busStopCode);
    writer.write(obj.serviceNo);
    writer.write(obj.stopDescription);
    writer.write(obj.sortOrder);
    writer.write(obj.customName);
    writer.write(obj.group?.index);
  }
}
