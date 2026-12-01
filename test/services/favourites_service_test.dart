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
  });
}
