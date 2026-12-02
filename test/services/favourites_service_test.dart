import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:where_is_my_bus/models/favourite.dart';
import 'package:where_is_my_bus/services/favourites_service.dart';

void main() {
  group('FavouritesService', () {
    late Box<Favourite> box;
    late FavouritesService service;

    setUp(() async {
      Hive.init('/tmp/hive_test_fav_${DateTime.now().millisecondsSinceEpoch}');
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(FavouriteAdapter());
      }
      box = await Hive.openBox<Favourite>(
        'favourites_test_${DateTime.now().millisecondsSinceEpoch}',
      );
      service = FavouritesService(box: box);
    });

    tearDown(() async {
      await box.clear();
      await box.close();
    });

    test('add creates a new favourite', () async {
      await service.add(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
      );

      expect(service.all, hasLength(1));
      expect(service.all[0].serviceNo, '961');
    });

    test('remove deletes a favourite by key', () async {
      await service.add(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
      );

      await service.remove('44229', '961');

      expect(service.all, isEmpty);
    });

    test('isFavourite returns true for existing favourite', () async {
      await service.add(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
      );

      expect(service.isFavourite('44229', '961'), isTrue);
      expect(service.isFavourite('44229', '66'), isFalse);
    });

    test('toggle adds if not favourite, removes if favourite', () async {
      await service.toggle(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
      );
      expect(service.isFavourite('44229', '961'), isTrue);

      await service.toggle(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
      );
      expect(service.isFavourite('44229', '961'), isFalse);
    });

    test('all returns favourites sorted by sortOrder', () async {
      await service.add(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
      );
      await service.add(
        busStopCode: '01012',
        serviceNo: '15',
        stopDescription: 'Hotel Grand Pacific',
      );

      final all = service.all;
      expect(all[0].sortOrder, lessThan(all[1].sortOrder));
    });

    test('topFavourites returns up to 4 for quick actions', () async {
      for (var i = 0; i < 6; i++) {
        await service.add(
          busStopCode: '0000$i',
          serviceNo: '${100 + i}',
          stopDescription: 'Stop $i',
        );
      }

      expect(service.topFavourites(4), hasLength(4));
    });
    Future<void> addThree() async {
      await service.add(busStopCode: 'A', serviceNo: '1', stopDescription: 'a');
      await service.add(busStopCode: 'B', serviceNo: '2', stopDescription: 'b');
      await service.add(busStopCode: 'C', serviceNo: '3', stopDescription: 'c');
    }

    List<String> keys(List<Favourite> favs) => favs.map((f) => f.key).toList();

    test('rename trims and caps at 30', () async {
      await addThree();
      await service.rename(
        'A_1',
        '   My very long name for the morning bus   ',
      );
      final name = service.all.first.customName!;
      expect(name.length, 30);
      expect(name, 'My very long name for the morn');
      expect(name.startsWith(' '), isFalse);
    });

    test('empty name restores stop name', () async {
      await addThree();
      await service.rename('A_1', 'Work');
      expect(service.all.first.displayName, 'Work');
      await service.rename('A_1', '   ');
      expect(service.all.first.customName, isNull);
      expect(service.all.first.displayName, 'a');
      await service.rename('A_1', 'Work');
      await service.rename('A_1', null);
      expect(service.all.first.displayName, 'a');
    });

    test('reorder persists sortOrder', () async {
      await addThree();
      // ReorderableListView semantics: move C (index 2) to the top.
      await service.reorder(2, 0);
      expect(keys(service.all), ['C_3', 'A_1', 'B_2']);
      // Move C (index 0) to the end: newIndex is past the end.
      await service.reorder(0, 3);
      expect(keys(service.all), ['A_1', 'B_2', 'C_3']);

      await box.close();
      box = await Hive.openBox<Favourite>(box.name);
      service = FavouritesService(box: box);
      expect(keys(service.all), ['A_1', 'B_2', 'C_3']);
      expect(service.all.map((f) => f.sortOrder), [0, 1, 2]);
    });

    test('08:00 shows goingOut first, 18:00 comingBack first', () async {
      await addThree();
      await service.setGroup('A_1', FavGroup.comingBack);
      await service.setGroup('C_3', FavGroup.goingOut);

      final morning = service.ordered(
        now: DateTime(2026, 12, 1, 8),
        grouping: true,
      );
      expect(keys(morning), ['C_3', 'B_2', 'A_1']);

      final evening = service.ordered(
        now: DateTime(2026, 12, 1, 18),
        grouping: true,
      );
      expect(keys(evening), ['A_1', 'B_2', 'C_3']);
    });

    test('grouping off keeps manual order', () async {
      await addThree();
      await service.setGroup('A_1', FavGroup.comingBack);
      await service.setGroup('C_3', FavGroup.goingOut);
      final off = service.ordered(
        now: DateTime(2026, 12, 1, 8),
        grouping: false,
      );
      expect(keys(off), ['A_1', 'B_2', 'C_3']);
    });

    test('setGroup null clears the group', () async {
      await addThree();
      await service.setGroup('A_1', FavGroup.goingOut);
      await service.setGroup('A_1', null);
      expect(service.all.first.group, isNull);
    });

    test('new favourites go to the end after a reorder', () async {
      await addThree();
      await service.remove('A', '1');
      await service.add(busStopCode: 'D', serviceNo: '4', stopDescription: 'd');
      expect(keys(service.all), ['B_2', 'C_3', 'D_4']);
    });
  });
}
