import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:where_is_my_bus/models/favourite.dart';

/// A frozen copy of the v1.0 adapter (typeId 1, four fields).
class _V1FavouriteAdapter extends TypeAdapter<Favourite> {
  @override
  final int typeId = 1;

  @override
  Favourite read(BinaryReader reader) => throw UnimplementedError();

  @override
  void write(BinaryWriter writer, Favourite obj) {
    writer.write(obj.busStopCode);
    writer.write(obj.serviceNo);
    writer.write(obj.stopDescription);
    writer.write(obj.sortOrder);
  }
}

void main() {
  test('v1 Favourite bytes still load', () async {
    final dir = await Directory.systemTemp.createTemp('fav_v1');
    Hive.init(dir.path);
    Hive.registerAdapter(_V1FavouriteAdapter(), override: true);
    var box = await Hive.openBox<Favourite>('v1_favs');
    await box.put(
      '44229_961',
      Favourite(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Int',
        sortOrder: 3,
      ),
    );
    await box.close();

    Hive.registerAdapter(FavouriteAdapter(), override: true);
    box = await Hive.openBox<Favourite>('v1_favs');
    final fav = box.get('44229_961')!;
    expect(fav.busStopCode, '44229');
    expect(fav.serviceNo, '961');
    expect(fav.stopDescription, 'Bt Batok Int');
    expect(fav.sortOrder, 3);
    expect(fav.customName, isNull);
    expect(fav.group, isNull);
    expect(fav.displayName, 'Bt Batok Int');

    // v2 round trip keeps the new fields.
    fav
      ..customName = 'Home'
      ..group = FavGroup.comingBack;
    await box.put(fav.key, fav);
    await box.close();
    box = await Hive.openBox<Favourite>('v1_favs');
    expect(box.get('44229_961')!.customName, 'Home');
    expect(box.get('44229_961')!.group, FavGroup.comingBack);
    await box.close();
  });

  test('displayName falls back to the stop name', () {
    final fav = Favourite(
      busStopCode: '44229',
      serviceNo: '961',
      stopDescription: 'Bt Batok Int',
      sortOrder: 0,
    );
    expect(fav.displayName, 'Bt Batok Int');
    fav.customName = '   ';
    expect(fav.displayName, 'Bt Batok Int');
    fav.customName = 'Work';
    expect(fav.displayName, 'Work');
  });

  group('Favourite', () {
    test('creates with required fields', () {
      final fav = Favourite(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
        sortOrder: 0,
      );

      expect(fav.busStopCode, '44229');
      expect(fav.serviceNo, '961');
      expect(fav.stopDescription, 'Bt Batok Ctrl');
      expect(fav.sortOrder, 0);
    });

    test('key generates unique identifier', () {
      final fav = Favourite(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
        sortOrder: 0,
      );

      expect(fav.key, '44229_961');
    });

    test('two favourites with same stop and service have same key', () {
      final fav1 = Favourite(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
        sortOrder: 0,
      );
      final fav2 = Favourite(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
        sortOrder: 1,
      );

      expect(fav1.key, fav2.key);
    });
  });
}
